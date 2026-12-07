import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/state/auth_scope.dart';
import 'package:selaras_mobile/features/donations/data/donations_api.dart';
import 'package:selaras_mobile/features/donations/models/donation_models.dart';
import 'package:selaras_mobile/features/donations/screens/donation_form_screen.dart';
import 'package:selaras_mobile/features/donations/screens/donations_screen.dart';
import 'package:selaras_mobile/features/donations/utils/donation_input.dart';

import 'support/fake_backend.dart';

class _ProofPicker extends FilePickerPlatform {
  PlatformFile? selection;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => selection;
}

final class _BrowserProof extends PlatformFile {
  final bytes = Uint8List.fromList('%PDF-fictional'.codeUnits);

  @override
  String get name => 'browser-proof.pdf';
  @override
  Uri get uri => Uri.parse('blob:https://example.invalid/proof');
  @override
  Never get xFile => throw UnsupportedError('No local file');
  @override
  int lengthSync() => bytes.length;
  @override
  Future<int> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() =>
      Stream.error(UnsupportedError('Browser blob stream is unavailable'));
}

const campaign = {
  'id': 41,
  'title': 'Restore the Riverside',
  'slug': 'riverside',
  'description': 'Fund native planting and restore the riverbank.',
  'image_url': null,
  'target_amount': '100000.00',
  'current_amount': '25000.25',
  'progress_percent': 25.5,
  'accepts_donations': false,
  'status': 'PUBLISHED',
  'starts_at': null,
  'ends_at': '2026-12-07T12:00:00+07:00',
};

const recentDonors = [
  {
    'display_name': 'Orang baik',
    'amount': '25000.25',
    'message': 'For the river',
    'verified_at': null,
  },
];

const receipt = {
  'id': 'a1111111-2222-4333-8444-555555555555',
  'campaign': 41,
  'amount': '25000.25',
  'message': 'For the river',
  'is_anonymous': true,
  'has_proof': true,
  'status': 'PENDING',
  'created_at': '2026-12-07T10:30:00+07:00',
};

void main() {
  testWidgets('pathless picker bytes clear the proof error and upload', (
    tester,
  ) async {
    final originalPicker = FilePickerPlatform.instance;
    final picker = _ProofPicker();
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = originalPicker);
    final auth = AuthController(
      api: FakeBackend().api,
      store: MemorySessionStore(savedSession()),
    );
    addTearDown(auth.dispose);
    await auth.restore();
    final platformFile = _BrowserProof();
    expect(platformFile.path, isNull);
    final uploads = <http.Request>[];
    await tester.pumpWidget(
      AuthScope(
        controller: auth,
        child: MaterialApp(
          home: DonationFormScreen(
            campaign: Campaign.fromJson(campaign),
            api: DonationsApi(
              client: MockClient((request) async {
                uploads.add(request);
                return http.Response('{"proof":["Test response"]}', 400);
              }),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nominal donasi'),
      '75000',
    );
    final submit = find.widgetWithText(FilledButton, 'Kirim donasi');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Unggah bukti transfer.'), findsOneWidget);

    picker.selection = platformFile;
    final pick = find.text('Pilih file');
    await tester.ensureVisible(pick);
    await tester.tap(pick);
    await tester.pumpAndSettle();
    expect(find.text(platformFile.name), findsOneWidget);
    expect(find.text('Unggah bukti transfer.'), findsNothing);

    picker.selection = null;
    await tester.tap(find.text('Ganti file'));
    await tester.pumpAndSettle();
    expect(find.text(platformFile.name), findsOneWidget);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(uploads.single.body, contains('filename="browser-proof.pdf"'));
    expect(uploads.single.body, contains('%PDF-fictional'));
  });

  test(
    'parses campaign and donor wall decimal strings and nullable values',
    () {
      final detail = CampaignDetail.fromJson({
        ...campaign,
        'recent_donors': recentDonors,
      });
      expect(detail.campaign.targetSen, 10000000);
      expect(detail.campaign.currentSen, 2500025);
      expect(detail.campaign.progressPercent, 25.5);
      expect(detail.campaign.imageUrl, isNull);
      expect(detail.campaign.startsAt, isNull);
      expect(detail.campaign.endsAt, DateTime.utc(2026, 12, 7, 5));
      expect(detail.recentDonors.single.displayName, 'Orang baik');
      expect(detail.recentDonors.single.verifiedAt, isNull);
      expect(rupiah(detail.recentDonors.single.amountSen), 'Rp 25.000,25');
    },
  );

  test('parses a rejected history entry with no proof', () {
    final entry = DonationHistoryEntry.fromJson({
      ...receipt,
      'campaign_title': 'Restore the Riverside',
      'campaign_slug': 'riverside',
      'rejection_reason': 'Proof unavailable',
      'has_proof': false,
      'status': 'REJECTED',
      'verified_at': null,
    });
    expect(entry.donation.status, DonationStatus.rejected);
    expect(entry.donation.hasProof, isFalse);
    expect(entry.rejectionReason, 'Proof unavailable');
    expect(entry.verifiedAt, isNull);
    expect(entry.donation.createdAt, DateTime.utc(2026, 12, 7, 3, 30));
  });

  test('validates amounts and proof size, extension, and signature', () {
    expect(normalizeAmount(' 75000,25 '), '75000.25');
    expect(validateAmount('9999999999.99'), isNull);
    for (final invalid in [
      '',
      '0',
      '-1',
      '1.001',
      '10000000000',
      '75.000,00',
    ]) {
      expect(validateAmount(invalid), isNotNull, reason: invalid);
    }
    final pdf = Uint8List.fromList('%PDF-fictional'.codeUnits);
    expect(validateProof('proof.PDF', pdf.length, pdf), isNull);
    expect(validateProof('proof.pdf', 0), isNotNull);
    expect(validateProof('proof.pdf', maxProofBytes + 1), isNotNull);
    expect(validateProof('proof.txt', pdf.length, pdf), isNotNull);
    expect(validateProof('proof.png', pdf.length, pdf), isNotNull);
  });

  test(
    'sends token for history and multipart creation, and parses 201',
    () async {
      final client = MockClient((request) async {
        expect(request.headers['authorization'], 'Token fictional-test-key');
        if (request.url.path.endsWith('/history/')) {
          return http.Response('[]', 200);
        }
        expect(request.url.path, '/api/v1/donations/create/');
        expect(request.method, 'POST');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data; boundary='),
        );
        expect(request.body, contains('name="campaign"'));
        expect(request.body, contains('name="proof"; filename="receipt.pdf"'));
        expect(request.body, contains('%PDF-test'));
        expect(request.body, contains('name="is_anonymous"'));
        return http.Response(jsonEncode(receipt), 201);
      });
      final api = DonationsApi(client: client);
      expect(await api.history('fictional-test-key'), isEmpty);
      final created = await api.create(
        token: 'fictional-test-key',
        campaign: 41,
        amount: '25000.25',
        proofName: 'receipt.pdf',
        proof: Uint8List.fromList('%PDF-test'.codeUnits),
        message: 'For the river',
        isAnonymous: true,
      );
      expect(created.status, DonationStatus.pending);
    },
  );

  test('maps DRF errors and malformed public responses', () async {
    final api = DonationsApi(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/history/')) {
          return http.Response('{}', 401);
        }
        if (request.url.path.endsWith('/create/')) {
          return http.Response('{"proof":["Invalid proof"]}', 400);
        }
        expect(request.headers.containsKey('authorization'), isFalse);
        return http.Response('{"wrong":"shape"}', 200);
      }),
    );
    await expectLater(
      api.history('fictional-test-key'),
      throwsA(
        isA<DonationsException>().having(
          (error) => error.statusCode,
          'status',
          401,
        ),
      ),
    );
    await expectLater(
      api.create(
        token: 'fictional-test-key',
        campaign: 41,
        amount: '10',
        proofName: 'proof.pdf',
        proof: Uint8List(0),
        message: '',
        isAnonymous: false,
      ),
      throwsA(
        isA<DonationsException>().having(
          (error) => error.fields['proof'],
          'proof error',
          'Invalid proof',
        ),
      ),
    );
    await expectLater(api.campaigns(), throwsA(isA<DonationsException>()));
  });

  testWidgets('campaign list retries a failed request and opens detail', (
    tester,
  ) async {
    var listCalls = 0;
    final api = DonationsApi(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/riverside/')) {
          return http.Response(
            jsonEncode({...campaign, 'recent_donors': recentDonors}),
            200,
          );
        }
        return ++listCalls == 1
            ? http.Response('{}', 503)
            : http.Response(jsonEncode([campaign]), 200);
      }),
    );
    await tester.pumpWidget(MaterialApp(home: DonationsScreen(api: api)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Restore the Riverside'), findsOneWidget);
    expect(find.text('Terkumpul Rp 25.000,25'), findsOneWidget);
    await tester.tap(find.text('Restore the Riverside'));
    await tester.pumpAndSettle();
    expect(find.text('Detail kampanye'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Orang baik'), 200);
    expect(find.text('Orang baik'), findsOneWidget);
    final donate = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Donasi sekarang'),
    );
    expect(donate.onPressed, isNull);
  });
}
