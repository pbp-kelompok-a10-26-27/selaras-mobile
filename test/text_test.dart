import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/utils/text.dart';

void main() {
  group('titleCase', () {
    test('capitalises each word', () {
      expect(titleCase('makanan berkelanjutan'), 'Makanan Berkelanjutan');
      expect(titleCase('hemat energi'), 'Hemat Energi');
      expect(titleCase('penghijauan'), 'Penghijauan');
    });

    test('tidies spacing and shouting', () {
      expect(titleCase('  DAUR   ulang '), 'Daur Ulang');
    });

    test('leaves symbols alone and handles nothing', () {
      expect(titleCase('alam & satwa'), 'Alam & Satwa');
      expect(titleCase(''), '');
      expect(titleCase('   '), '');
    });
  });
}
