import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/utils/rupiah.dart';
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/core/widgets/user_avatar.dart';
import 'package:selaras_mobile/features/accounts/models/app_user.dart';
import 'package:selaras_mobile/features/home/models/home_data.dart';
import 'package:selaras_mobile/features/home/utils/greeting.dart';

import 'support/fake_backend.dart';
import 'support/fake_home.dart';

import 'package:selaras_mobile/features/articles/screens/article_detail_screen.dart';
import 'package:selaras_mobile/features/challenges/screens/challenge_detail_screen.dart';
import 'package:selaras_mobile/features/donations/screens/campaign_detail_screen.dart';
import 'package:flutter_svg/flutter_svg.dart';

Finder title(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Finder shortcut(String label) => find.descendant(
  of: find.byKey(const Key('shortcuts')),
  matching: find.text(label),
);

void main() {
  late FakeBackend backend;
  late FakeHome server;

  setUp(() {
    backend = FakeBackend();
    server = FakeHome(backend);
  });

  Future<void> openHome(
    WidgetTester tester, {
    Size size = const Size(420, 2600),
  }) => pumpApp(tester, backend: backend, session: savedSession(), size: size);

  test('formats money the Indonesian way', () {
    expect(rupiah('1250000.00'), 'Rp 1.250.000');
    expect(rupiah(0), 'Rp 0');
    expect(rupiah(999), 'Rp 999');
    expect(rupiah(1000), 'Rp 1.000');
    expect(rupiah(null), 'Rp 0');
  });

  test('reads a home from a server that has no trending or personalising', () {
    final json = {...sampleHome()}
      ..remove('trending')
      ..remove('personalized');

    final data = HomeData.fromJson(json);

    expect(data.trending.isEmpty, isTrue);
    expect(data.personalized, isFalse);
    expect(data.articles, hasLength(1));
  });

  test('greets by the time of day', () {
    expect(greeting(DateTime(2026, 1, 1, 6)), 'Pagi');
    expect(greeting(DateTime(2026, 1, 1, 12)), 'Siang');
    expect(greeting(DateTime(2026, 1, 1, 16)), 'Sore');
    expect(greeting(DateTime(2026, 1, 1, 21)), 'Malam');
    expect(greeting(DateTime(2026, 1, 1, 2)), 'Malam');
  });

  group('member home', () {
    testWidgets('greets and shows the profile at a glance', (tester) async {
      await openHome(tester);

      expect(find.textContaining(', steven!'), findsOneWidget);
      expect(find.text('Pejuang Sepeda'), findsOneWidget);
      expect(find.text('Profil 50% lengkap'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Artikel dibaca'), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const Key('profile-card')));
      expect(title('Akun'), findsOneWidget);
    });

    testWidgets('offers the features one tap away', (tester) async {
      await openHome(tester);

      for (final (label, page) in [
        ('Artikel', 'Artikel'),
        ('Challenge', 'Challenge'),
        ('Feed', 'Feed'),
        ('Donasi', 'Donasi'),
        ('Bantuan', 'Bantuan'),
        ('Buat tiket', 'Tiket baru'),
        ('Lencana', 'Lencana'),
        ('Akun', 'Akun'),
      ]) {
        await tapAndSettle(tester, shortcut(label));
        expect(title(page), findsOneWidget, reason: label);
        await back(tester);
      }
      expect(shortcut('Admin'), findsNothing);
    });

    testWidgets('gives each shortcut its own 3D picture', (tester) async {
      await openHome(tester);

      final pictures = find.descendant(
        of: find.byKey(const Key('shortcuts')),
        matching: find.byType(SvgPicture),
      );
      expect(pictures, findsNWidgets(8));
      expect(
        find.descendant(
          of: find.byKey(const Key('shortcuts')),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
    });

    testWidgets('has a search bar beside the profile', (tester) async {
      await openHome(tester);

      final search = find.byKey(const Key('home-search'));
      final profile = find.byKey(const Key('home-profile-button'));
      expect(search, findsOneWidget);
      expect(profile, findsOneWidget);
      // On one row, search first and the profile picture at the end
      expect(
        tester.getCenter(search).dy,
        closeTo(tester.getCenter(profile).dy, 4),
      );
      expect(
        tester.getCenter(search).dx,
        lessThan(tester.getCenter(profile).dx),
      );
      expect(find.text('Cari tugas, artikel, atau challenge'), findsOneWidget);

      await tapAndSettle(tester, profile);
      expect(title('Akun'), findsOneWidget);
    });

    testWidgets('jumps straight to the task that was searched', (tester) async {
      await openHome(tester);

      await tapAndSettle(tester, find.byKey(const Key('home-search')));
      final field = find.byKey(const Key('search-field'));
      expect(field, findsOneWidget);
      expect(
        tester.widget<TextField>(field).focusNode?.hasFocus ??
            tester.widget<TextField>(field).autofocus,
        isTrue,
      );
      // Common tasks are offered before anything is typed
      expect(find.text('Dukung kampanye lingkungan'), findsOneWidget);

      await tester.enterText(field, 'sumbang');
      await tester.pumpAndSettle();
      expect(find.text('Challenge'), findsNothing);
      await tapAndSettle(tester, find.text('Donasi'));
      expect(title('Donasi'), findsOneWidget);

      // Back is Beranda, not the search page again
      await back(tester);
      expect(find.text('Akses cepat'), findsOneWidget);
    });

    testWidgets('says when nothing matches and lets the user clear it', (
      tester,
    ) async {
      await openHome(tester);
      await tapAndSettle(tester, find.byKey(const Key('home-search')));

      await tester.enterText(find.byKey(const Key('search-field')), 'zzzzzz');
      // Not "nothing" until the server has answered too
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('Nggak ketemu'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Hapus pencarian'));
      expect(find.text('Nggak ketemu'), findsNothing);
      expect(find.text('Dukung kampanye lingkungan'), findsOneWidget);
    });

    testWidgets('closes with the back button', (tester) async {
      await openHome(tester);
      await tapAndSettle(tester, find.byKey(const Key('home-search')));

      await tapAndSettle(tester, find.byType(BackButton));
      expect(find.text('Akses cepat'), findsOneWidget);
    });

    testWidgets('asks a guest to sign in before pages that need an account', (
      tester,
    ) async {
      await pumpApp(
        tester,
        backend: backend,
        guest: true,
        size: const Size(420, 2600),
      );
      await tapAndSettle(tester, find.byKey(const Key('home-search')));

      await tester.enterText(find.byKey(const Key('search-field')), 'lencana');
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Lencana'));
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
    });

    testWidgets('gives admins a way into their dashboard', (tester) async {
      const admin = AppUser(
        id: 'u-1',
        username: 'steven',
        email: 'steven@example.com',
        displayName: 'Steven',
        role: 'admin',
      );
      backend.override = (request) => request.url.path.endsWith('/me/')
          ? jsonResponse(admin.toJson())
          : null;
      FakeHome(backend);

      await pumpApp(
        tester,
        backend: backend,
        session: const AuthSession(token: 'token-1', user: admin),
        size: const Size(420, 2600),
      );

      expect(shortcut('Admin'), findsOneWidget);
    });

    testWidgets('lists what needs attention and takes you there', (
      tester,
    ) async {
      await openHome(tester);

      expect(find.text('1 tiket masih berjalan'), findsOneWidget);
      expect(find.text('2 donasi nunggu verifikasi'), findsOneWidget);
      expect(find.text('1 challenge belum check-in'), findsOneWidget);

      await tapAndSettle(tester, find.text('1 tiket masih berjalan'));
      expect(title('Bantuan'), findsOneWidget);
    });

    testWidgets('shows the challenges followed with their progress', (
      tester,
    ) async {
      await openHome(tester);

      expect(find.text('Bawa botol sendiri'), findsOneWidget);
      expect(find.text('2 dari 7 check-in'), findsOneWidget);
      expect(find.text('3 hari lagi'), findsOneWidget);
      expect(find.text('Belum check-in hari ini'), findsOneWidget);
      expect(find.text('Selesai 🎉'), findsNothing);
      expect(find.text('Target tercapai'), findsOneWidget);

      await tapAndSettle(tester, find.text('Bawa botol sendiri'));
      await tapAndSettle(tester, find.text('Buka Challenge'));
      // Straight to that challenge, not just the list
      expect(
        tester
            .widget<ChallengeDetailScreen>(find.byType(ChallengeDetailScreen))
            .slug,
        'bawa-botol',
      );
    });

    testWidgets('keeps recently read articles within reach', (tester) async {
      await openHome(tester);

      expect(find.text('Terakhir kamu baca'), findsOneWidget);
      await tapAndSettle(tester, find.text('Cara bikin kompos'));
      expect(find.text('Ringkasan Cara bikin kompos'), findsOneWidget);
      await tapAndSettle(tester, find.text('Buka Artikel'));
      expect(
        tester
            .widget<ArticleDetailScreen>(find.byType(ArticleDetailScreen))
            .slug,
        'cara-bikin-kompos',
      );

      // Closing the reader leaves home working
      await back(tester);
      expect(find.text('Terakhir kamu baca'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows reading ideas, campaigns and community goals', (
      tester,
    ) async {
      await openHome(tester);

      expect(find.text('Hemat air di rumah'), findsOneWidget);
      expect(find.text('Rp 1.250.000 dari Rp 5.000.000'), findsOneWidget);
      expect(find.text('Baca bareng'), findsOneWidget);
      expect(find.text('150 dari 200 artikel'), findsOneWidget);
      expect(find.text('Bagianmu: 3'), findsOneWidget);

      await tapAndSettle(tester, find.text('Bersihkan Sungai Ciliwung'));
      await tapAndSettle(tester, find.text('Buka Donasi'));
      expect(
        tester
            .widget<CampaignDetailScreen>(find.byType(CampaignDetailScreen))
            .slug,
        'sungai',
      );
    });

    group('trending', () {
      Finder tab(String name) => find.byKey(Key('trending-tab-$name'));

      testWidgets('shows the popular feeds as cards of their own', (
        tester,
      ) async {
        await openHome(tester);

        final feeds = find.byKey(const Key('popular-feeds'));
        expect(find.text('Feed terpopuler'), findsOneWidget);
        expect(
          find.descendant(
            of: feeds,
            matching: find.text('Seminggu naik sepeda ke kampus'),
          ),
          findsOneWidget,
        );
        // Who wrote it, and how much people liked and commented
        expect(
          find.descendant(of: feeds, matching: find.text('Ayu')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: feeds, matching: find.text('@ayu')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: feeds, matching: find.text('17')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: feeds, matching: find.text('4')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: feeds, matching: find.byType(UserAvatar)),
          findsOneWidget,
        );
      });

      testWidgets('shows at most five, most popular first', (tester) async {
        Map<String, dynamic> post(int i) => {
          'id': 'p$i',
          'excerpt': 'Cerita nomor $i',
          'author': {'name': 'Ayu', 'username': 'ayu', 'avatar_url': ''},
          'like_count': 20 - i,
          'comment_count': 0,
          'image_url': null,
        };
        server.data = {
          ...sampleHome(),
          'trending': {
            ...sampleTrending(),
            'feeds': [for (var i = 1; i <= 7; i++) post(i)],
          },
        };
        await openHome(tester);

        final texts = tester
            .widgetList<Text>(
              find.descendant(
                of: find.byKey(const Key('popular-feeds')),
                matching: find.textContaining('Cerita nomor'),
              ),
            )
            .map((t) => t.data)
            .toList();
        expect(texts.first, 'Cerita nomor 1');
        expect(texts, hasLength(5));
      });

      testWidgets('shows a feed without a username too', (tester) async {
        server.data = {
          ...sampleHome(),
          'trending': {
            ...sampleTrending(),
            'feeds': [
              {
                'id': 'p9',
                'excerpt': 'Tanpa username',
                'author': {'name': 'Budi'},
                'like_count': 1,
                'comment_count': 0,
                'image_url': null,
              },
            ],
          },
        };
        await openHome(tester);

        expect(find.text('Tanpa username'), findsOneWidget);
        expect(find.textContaining('@'), findsNothing);
      });

      testWidgets('switches between articles, challenges, donations', (
        tester,
      ) async {
        await openHome(tester);

        // Feeds have their own section, so the tabs start at articles
        expect(tab('feeds'), findsNothing);
        expect(find.text('Kompos untuk pemula'), findsOneWidget);
        expect(find.text('Kompos · 30 pembaca'), findsOneWidget);

        await tapAndSettle(tester, tab('challenges'));
        expect(find.text('Jalan kaki seminggu'), findsOneWidget);
        expect(find.text('25 peserta · 3 hari lagi'), findsOneWidget);

        await tapAndSettle(tester, tab('campaigns'));
        expect(find.text('Tanam seribu mangrove'), findsOneWidget);
        expect(find.text('Terkumpul 45%'), findsOneWidget);
        expect(find.text('Kompos untuk pemula'), findsNothing);
      });

      testWidgets('jumps straight to what is tapped', (tester) async {
        await openHome(tester);

        await tapAndSettle(tester, find.text('Kompos untuk pemula'));
        expect(
          tester
              .widget<ArticleDetailScreen>(find.byType(ArticleDetailScreen))
              .slug,
          'kompos-untuk-pemula',
        );
        await back(tester);

        await tapAndSettle(tester, tab('challenges'));
        await tapAndSettle(tester, find.text('Jalan kaki seminggu'));
        expect(
          tester
              .widget<ChallengeDetailScreen>(find.byType(ChallengeDetailScreen))
              .slug,
          'jalan-kaki-seminggu',
        );
        await back(tester);

        await tapAndSettle(tester, tab('campaigns'));
        await tapAndSettle(tester, find.text('Tanam seribu mangrove'));
        expect(
          tester
              .widget<CampaignDetailScreen>(find.byType(CampaignDetailScreen))
              .slug,
          'mangrove',
        );
        await back(tester);

        // Feeds have no page of their own: the feed opens
        await tapAndSettle(tester, find.text('Seminggu naik sepeda ke kampus'));
        expect(find.text('Apa kabar hijau hari ini?'), findsOneWidget);
      });

      testWidgets('lists up to five of each kind', (tester) async {
        Map<String, dynamic> article(int i) => {
          'slug': 'a$i',
          'title': 'Artikel ke-$i',
          'category': 'Kompos',
          'reads': 10 - i,
        };
        Map<String, dynamic> challenge(int i) => {
          'slug': 'c$i',
          'title': 'Challenge ke-$i',
          'participants': 10 - i,
          'days_left': i,
        };
        Map<String, dynamic> campaign(int i) => {
          'slug': 'k$i',
          'title': 'Donasi ke-$i',
          'image_url': null,
          'target_amount': '1000.00',
          'collected': '${i * 100}.00',
          'percent': i * 10,
          'ends_at': null,
        };
        server.data = {
          ...sampleHome(),
          'trending': {
            'feeds': <Object>[],
            'articles': [for (var i = 1; i <= 7; i++) article(i)],
            'challenges': [for (var i = 1; i <= 7; i++) challenge(i)],
            'campaigns': [for (var i = 1; i <= 7; i++) campaign(i)],
          },
        };
        await openHome(tester);

        int rows(String prefix) =>
            find.textContaining(prefix).evaluate().length;

        expect(rows('Artikel ke-'), 5);
        await tapAndSettle(tester, tab('challenges'));
        expect(rows('Challenge ke-'), 5);
        await tapAndSettle(tester, tab('campaigns'));
        expect(rows('Donasi ke-'), 5);
      });

      testWidgets('leaves out the kinds with nothing popular', (tester) async {
        server.data = {
          ...sampleHome(),
          'trending': {
            ...sampleTrending(),
            'feeds': <Object>[],
            'campaigns': <Object>[],
          },
        };
        await openHome(tester);

        expect(find.text('Feed terpopuler'), findsNothing);
        expect(tab('campaigns'), findsNothing);
        // The first kind that has something is the one shown
        expect(find.text('Kompos untuk pemula'), findsOneWidget);
      });

      testWidgets('is gone when nothing is popular, or the server is old', (
        tester,
      ) async {
        server.data = emptyHome();
        await openHome(tester);
        expect(find.text('Lagi ramai'), findsNothing);
        expect(find.text('Feed terpopuler'), findsNothing);
      });

      testWidgets('guests see it too', (tester) async {
        await pumpApp(
          tester,
          backend: backend,
          guest: true,
          size: const Size(420, 2600),
        );

        expect(find.text('Lagi ramai'), findsOneWidget);
        expect(find.text('Feed terpopuler'), findsOneWidget);
      });
    });

    group('personalisation', () {
      testWidgets('invites a member who has not personalised yet', (
        tester,
      ) async {
        await openHome(tester);

        expect(find.text('Bikin Berandamu makin pas'), findsOneWidget);

        await tapAndSettle(tester, find.text('Bikin Berandamu makin pas'));

        expect(find.text('Kenalan dulu, yuk'), findsOneWidget);
      });

      testWidgets('is quiet once it is done', (tester) async {
        backend.profile['personalized'] = true;
        await openHome(tester);

        expect(find.text('Bikin Berandamu makin pas'), findsNothing);
      });

      testWidgets('is not offered to guests', (tester) async {
        await pumpApp(
          tester,
          backend: backend,
          guest: true,
          size: const Size(420, 2600),
        );

        expect(find.text('Bikin Berandamu makin pas'), findsNothing);
      });

      testWidgets('says when the reading ideas were picked for you', (
        tester,
      ) async {
        server.data = {...sampleHome(), 'personalized': true};
        await openHome(tester);

        expect(find.text('Dipilihin buat kamu'), findsOneWidget);
        expect(find.text('Bacaan buat kamu'), findsNothing);
      });

      testWidgets('keeps the plain title before that', (tester) async {
        await openHome(tester);

        expect(find.text('Bacaan buat kamu'), findsOneWidget);
      });

      testWidgets('refreshes after finishing the steps', (tester) async {
        await openHome(tester);
        final before = server.calls;

        await tapAndSettle(tester, find.text('Bikin Berandamu makin pas'));
        await tapAndSettle(tester, find.text('Lanjut'));
        for (var i = 0; i < 3; i++) {
          await tapAndSettle(tester, find.text('Lewati'));
        }
        await tapAndSettle(tester, find.text('Selesai'));
        await tapAndSettle(tester, find.text('Mulai jelajah'));

        expect(server.calls, greaterThan(before));
        expect(find.text('Bikin Berandamu makin pas'), findsNothing);
      });
    });

    testWidgets('nudges a new member to start', (tester) async {
      server.data = emptyHome();
      await openHome(tester);

      expect(find.text('Belum ikut challenge nih'), findsOneWidget);
      expect(find.text('Belum ada bacaan'), findsOneWidget);
      expect(find.text('Perlu kamu cek'), findsNothing);
      await tapAndSettle(tester, find.text('Cari challenge'));
      expect(title('Challenge'), findsOneWidget);
    });

    testWidgets('keeps the shortcuts when loading fails, and retries', (
      tester,
    ) async {
      server.broken = true;
      await openHome(tester);

      expect(find.text('Server lagi sibuk.'), findsOneWidget);
      expect(shortcut('Feed'), findsOneWidget);

      server.broken = false;
      await tapAndSettle(tester, find.text('Coba lagi'));
      expect(find.text('Bawa botol sendiri'), findsOneWidget);
    });

    testWidgets('refreshes when you come back to it', (tester) async {
      await openHome(tester);
      final before = server.calls;
      server.data = emptyHome();

      await tapAndSettle(tester, shortcut('Feed'));
      await back(tester);

      expect(server.calls, before + 1);
      expect(find.text('Belum ikut challenge nih'), findsOneWidget);
    });
  });

  testWidgets('guests browse public content and are invited in', (
    tester,
  ) async {
    await pumpApp(
      tester,
      backend: backend,
      guest: true,
      size: const Size(420, 2600),
    );

    expect(find.text('Masuk biar progresmu kesimpan'), findsOneWidget);
    expect(find.text('Hemat air di rumah'), findsOneWidget);
    expect(find.text('Terakhir kamu baca'), findsNothing);
    expect(backend.requests.last.headers.containsKey('Authorization'), isFalse);
  });

  group('layout', () {
    testWidgets('survives a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openHome(tester, size: const Size(320, 4000));

      expect(tester.takeException(), isNull);
    });

    testWidgets('uses the width of a tablet', (tester) async {
      await openHome(tester, size: const Size(1024, 1400));

      final first = tester.getTopLeft(shortcut('Artikel'));
      final last = tester.getTopLeft(shortcut('Akun'));
      expect(last.dy, first.dy);
      expect(tester.takeException(), isNull);
    });
  });
}
