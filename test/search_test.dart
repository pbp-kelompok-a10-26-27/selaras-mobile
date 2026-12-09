import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/features/home/search/search_destinations.dart';

List<String> titles(String query, {bool signedIn = true, bool admin = false}) =>
    searchDestinations(
      query,
      signedIn: signedIn,
      isAdmin: admin,
    ).map((item) => item.title).toList();

void main() {
  test('no query lists the common tasks, without admin ones for members', () {
    final all = titles('');
    expect(all, containsAll(['Artikel', 'Challenge', 'Feed', 'Donasi']));
    expect(all, contains('Buat tiket baru'));
    expect(all, isNot(contains('Dashboard Admin')));
  });

  test('admins can jump to their dashboard', () {
    expect(titles('', admin: true), contains('Dashboard Admin'));
    expect(titles('admin', admin: true), contains('Dashboard Admin'));
    expect(titles('admin'), isNot(contains('Dashboard Admin')));
  });

  test('finds a task by what the user means, not only its name', () {
    expect(titles('tantangan'), contains('Challenge'));
    expect(titles('sandi'), contains('Ganti kata sandi'));
    expect(titles('foto'), contains('Edit profil'));
    expect(titles('medali'), contains('Lencana'));
    expect(titles('lapor'), containsAll(['Bantuan', 'Buat tiket baru']));
  });

  test('ignores case, extra spaces and word order', () {
    expect(titles('  DONASI '), contains('Donasi'));
    expect(titles('tiket buat'), contains('Buat tiket baru'));
  });

  test('puts the best match first', () {
    expect(titles('feed').first, 'Feed');
    expect(titles('tiket').first, 'Buat tiket baru');
  });

  test('says nothing matches instead of guessing', () {
    expect(titles('zzzzzz'), isEmpty);
  });

  test('points each task at its page', () {
    final byTitle = {
      for (final item in searchDestinations('', signedIn: true, isAdmin: true))
        item.title: item,
    };
    expect(byTitle['Donasi']!.route, AppRoutes.donations);
    expect(byTitle['Lencana']!.route, AppRoutes.badges);
    expect(byTitle['Dashboard Admin']!.route, AppRoutes.dashboard);
    expect(byTitle['Lencana']!.needsAccount, isTrue);
    expect(byTitle['Artikel']!.needsAccount, isFalse);
  });
}
