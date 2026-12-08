import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../models/donation_models.dart';

class DonationsException implements Exception {
  const DonationsException(
    this.message, {
    this.statusCode,
    this.fields = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fields;
}

class DonationsApi {
  const DonationsApi({this.client});
  final http.Client? client;

  Future<List<Campaign>> campaigns() => _send(
    http.Request('GET', Uri.parse(ApiEndpoints.donationCampaigns)),
    200,
    (json) =>
        (json as List).map((item) => Campaign.fromJson(item as Json)).toList(),
  );

  Future<CampaignDetail> campaign(String slug) => _send(
    http.Request(
      'GET',
      Uri.parse(
        '${ApiEndpoints.donationCampaigns}${Uri.encodeComponent(slug)}/',
      ),
    ),
    200,
    (json) => CampaignDetail.fromJson(json as Json),
  );

  Future<List<DonationHistoryEntry>> history(String token) => _send(
    http.Request('GET', Uri.parse('${ApiEndpoints.donations}history/')),
    200,
    (json) => (json as List)
        .map((item) => DonationHistoryEntry.fromJson(item as Json))
        .toList(),
    token: token,
  );

  Future<DonationReceipt> create({
    required String token,
    required int campaign,
    required String amount,
    required String proofName,
    required Uint8List proof,
    required String message,
    required bool isAnonymous,
  }) {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse('${ApiEndpoints.donations}create/'),
          )
          ..fields.addAll({
            'campaign': '$campaign',
            'amount': amount,
            'message': message,
            'is_anonymous': '$isAnonymous',
          })
          ..files.add(
            http.MultipartFile.fromBytes('proof', proof, filename: proofName),
          );
    return _send(
      request,
      201,
      (json) => DonationReceipt.fromJson(json as Json),
      token: token,
    );
  }

  Future<T> _send<T>(
    http.BaseRequest request,
    int successCode,
    T Function(Object?) parse, {
    String? token,
  }) async {
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';
    final transport = client ?? http.Client();
    try {
      final response = await transport
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != successCode) throw _error(response);
      return parse(jsonDecode(utf8.decode(response.bodyBytes)));
    } on TimeoutException {
      throw const DonationsException(
        'Server terlalu lama merespons. Coba lagi.',
      );
    } on http.ClientException {
      throw const DonationsException(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    } on FormatException {
      throw const DonationsException('Format respons donasi tidak valid.');
    } on TypeError {
      throw const DonationsException('Format respons donasi tidak valid.');
    } finally {
      if (client == null) transport.close();
    }
  }

  DonationsException _error(http.Response response) {
    final status = response.statusCode;
    if (status == 400) {
      final fields = <String, String>{};
      try {
        final json = jsonDecode(utf8.decode(response.bodyBytes));
        if (json is Json) {
          for (final entry in json.entries) {
            final value = entry.value;
            if (value is String) fields[entry.key] = value;
            if (value is List) {
              final messages = value.whereType<String>().join('\n');
              if (messages.isNotEmpty) fields[entry.key] = messages;
            }
          }
        }
      } on FormatException {
        // Keep the generic validation message for a non-JSON error response.
      }
      return DonationsException(
        'Periksa kembali data donasi.',
        statusCode: status,
        fields: fields,
      );
    }
    final message = switch (status) {
      401 => 'Sesi berakhir. Masuk kembali untuk melanjutkan.',
      403 => 'Akses donasi ditolak.',
      404 => 'Kampanye tidak ditemukan.',
      _ => 'Permintaan donasi gagal (HTTP $status). Coba lagi.',
    };
    return DonationsException(message, statusCode: status);
  }
}
