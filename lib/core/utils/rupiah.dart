/// "Rp1.250.000". Takes the server's decimal strings as well as numbers.
String rupiah(Object? amount) {
  final value = amount is num ? amount : num.tryParse('$amount') ?? 0;
  final digits = value.truncate().abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
    grouped.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}Rp$grouped';
}
