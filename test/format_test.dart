import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/utils/dates.dart';
import 'package:selaras_mobile/core/utils/rupiah.dart';
import 'package:selaras_mobile/features/challenges/utils/challenge_formatters.dart';
import 'package:selaras_mobile/features/donations/utils/donation_input.dart'
    as donations;

void main() {
  test('every module writes money the way the website does', () {
    expect(rupiah(1250000), 'Rp 1.250.000');
    expect(ChallengeFormatters.rupiah(1250000), 'Rp 1.250.000');
    expect(donations.rupiah(125000000), 'Rp 1.250.000');
    expect(donations.rupiah(125000050), 'Rp 1.250.000,50');
    expect(rupiah(-1500), '-Rp 1.500');
  });

  test('dates are written in Indonesian', () {
    final date = DateTime(2026, 11, 1);
    expect(formatDate(date), '1 November 2026');
    expect(shortDate(date), '1 Nov 2026');
    expect(shortDate(DateTime(2026, 8, 3)), '3 Agu 2026');
    expect(dateWithWeekday(date), 'Minggu, 1 November 2026');
  });
}
