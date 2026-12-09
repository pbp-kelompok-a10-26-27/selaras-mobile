/// Groups digits the Indonesian way: `1250000` becomes `1.250.000`.
String groupThousands(int value) {
  final digits = value.abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
    grouped.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}$grouped';
}

/// `Rp 1.250.000`, as the website writes it. Takes the server's decimal strings
/// as well as numbers.
String rupiah(Object? amount) {
  final value = amount is num ? amount : num.tryParse('$amount') ?? 0;
  final whole = value.truncate();
  return '${value < 0 ? '-' : ''}Rp ${groupThousands(whole.abs())}';
}
