/// Qué está mal en un campo del registro o del perfil.
enum FieldError {
  required,
  nameTooShort,
  nameTooLong,
  nameInvalid,
  emailInvalid,
  ageInvalid,
  ageTooYoung,
  passwordTooShort,
  passwordTooLong,
  passwordNeedsLetterAndNumber,
  passwordTooEasy,
  passwordsDiffer,
}

/// Comprobaciones de cada campo. Devuelven `null` si el dato es válido.
///
/// `firestore.rules` repite las de tamaño, edad y correo: así tampoco se puede
/// guardar un dato falso saltándose la app.
abstract final class Validators {
  static const int minNameLength = 2;
  static const int maxNameLength = 40;
  static const int maxEmailLength = 254;

  /// La misma edad mínima que dicen los Términos y la ficha de Google Play.
  static const int minAge = 13;
  static const int maxAge = 120;
  static const int minPasswordLength = 10;
  static const int maxPasswordLength = 128;

  /// Letras de cualquier idioma, con espacios, guiones, apóstrofos y puntos
  /// («Ma. José», «O'Higgins», «Pérez-Luna»). Sin números ni otros signos.
  static final RegExp _name = RegExp(
    r"^\p{L}[\p{L}\p{M}]*(?:[ .'’-]{1,2}[\p{L}\p{M}]+)*\.?$",
    unicode: true,
  );
  static final RegExp _repeated = RegExp(r'(.)\1\1', caseSensitive: false);
  static final RegExp _spaces = RegExp(r'\s+');

  /// Quita los espacios de más.
  static String cleanName(String value) =>
      value.trim().replaceAll(_spaces, ' ');

  static FieldError? name(String value) {
    final text = cleanName(value);
    if (text.isEmpty) return FieldError.required;
    if (text.length > maxNameLength) return FieldError.nameTooLong;
    if (!_name.hasMatch(text) || _repeated.hasMatch(text)) {
      return FieldError.nameInvalid;
    }
    if (text.length < minNameLength) return FieldError.nameTooShort;
    return null;
  }

  static final RegExp _email = RegExp(
    r'^[A-Za-z0-9_%+-]+(?:\.[A-Za-z0-9_%+-]+)*'
    r'@(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,24}$',
  );

  static String cleanEmail(String value) => value.trim().toLowerCase();

  static FieldError? email(String value) {
    final text = cleanEmail(value);
    if (text.isEmpty) return FieldError.required;
    if (text.length > maxEmailLength ||
        text.indexOf('@') > 64 ||
        !_email.hasMatch(text) ||
        // «.con» no existe: es «.com» mal escrito.
        text.endsWith('.con')) {
      return FieldError.emailInvalid;
    }
    return null;
  }

  static final RegExp _digits = RegExp(r'^[0-9]{1,3}$');

  static FieldError? age(String value) {
    final text = value.trim();
    if (text.isEmpty) return FieldError.required;
    if (!_digits.hasMatch(text)) return FieldError.ageInvalid;
    final years = int.parse(text);
    if (years < 1 || years > maxAge) return FieldError.ageInvalid;
    return years < minAge ? FieldError.ageTooYoung : null;
  }

  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digit = RegExp('[0-9]');

  /// Contraseña nueva. [personal]: nombre, apellido y correo, que no puede
  /// contener porque son lo primero que se prueba para adivinarla.
  static FieldError? newPassword(
    String value, {
    Iterable<String> personal = const [],
  }) {
    if (value.isEmpty) return FieldError.required;
    if (value.length < minPasswordLength) return FieldError.passwordTooShort;
    if (value.length > maxPasswordLength) return FieldError.passwordTooLong;
    if (!_letter.hasMatch(value) || !_digit.hasMatch(value)) {
      return FieldError.passwordNeedsLetterAndNumber;
    }
    final lower = value.toLowerCase();
    final words = [
      for (final text in personal)
        ...text.trim().toLowerCase().split('@').first.split(_spaces),
      ..._common,
    ];
    if (words.any((word) => word.length >= 4 && lower.contains(word)) ||
        lower.split('').toSet().length < 5) {
      return FieldError.passwordTooEasy;
    }
    return null;
  }

  static const List<String> _common = [
    '12345',
    '54321',
    'qwerty',
    'asdfg',
    'password',
    'contraseña',
    'contrasena',
    'senha',
    'auralis',
  ];
}
