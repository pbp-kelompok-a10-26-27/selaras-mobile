/// Client-side checks that catch mistakes early. The server has the final say.
class AuthValidators {
  static final RegExp _username = RegExp(
    r'^[\p{L}\p{N}_.@+-]+$',
    unicode: true,
  );
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _digitsOnly = RegExp(r'^\d+$');

  static const int minPasswordLength = 8;

  static String? requiredField(String value, String message) =>
      value.trim().isEmpty ? message : null;

  static String? username(String value) {
    final name = value.trim();
    if (name.isEmpty) return 'Isi username kamu.';
    if (name.length > 150) return 'Username maksimal 150 karakter.';
    if (!_username.hasMatch(name)) {
      return 'Hanya huruf, angka, dan @ . + - _ (tanpa spasi).';
    }
    return null;
  }

  static String? email(String value) {
    final email = value.trim();
    if (email.isEmpty) return 'Isi alamat email kamu.';
    if (!_email.hasMatch(email)) return 'Format email belum benar.';
    return null;
  }

  static String? newPassword(String value) {
    if (value.isEmpty) return 'Isi kata sandi.';
    if (value.length < minPasswordLength) return 'Minimal 8 karakter.';
    if (_digitsOnly.hasMatch(value)) return 'Jangan cuma angka.';
    return null;
  }

  static String? confirmation(String value, String password) {
    if (value.isEmpty) return 'Ulangi kata sandi kamu.';
    if (value != password) return 'Kedua kata sandi tidak sama.';
    return null;
  }

  /// 0 (empty) to 4 (strong), the same scale as the website's meter.
  static int passwordScore(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= 8) score++;
    if (value.length >= 12) score++;
    if (RegExp('[a-z]').hasMatch(value) && RegExp('[A-Z]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(value)) score++;
    if (RegExp('[^A-Za-z0-9]').hasMatch(value)) score++;
    if (_digitsOnly.hasMatch(value) || value.length < minPasswordLength) {
      score = score.clamp(0, 1);
    }
    return score.clamp(1, 4);
  }

  static bool isDigitsOnly(String value) => _digitsOnly.hasMatch(value);
}
