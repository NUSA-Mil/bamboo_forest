class AppValidators {
  const AppValidators._();

  static String? requiredField(String? value, [String fieldName = 'Поле']) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName обязательно для заполнения';
    }
    return null;
  }

  static String? lengthRange(
    String? value, {
    required int min,
    required int max,
    String fieldName = 'Поле',
    bool required = true,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return required ? '$fieldName обязательно для заполнения' : null;
    }
    if (text.length < min) {
      return '$fieldName: минимум $min симв.';
    }
    if (text.length > max) {
      return '$fieldName: максимум $max симв.';
    }
    return null;
  }

  static String? intRange(
    String? value, {
    required int min,
    required int max,
    String fieldName = 'Значение',
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return '$fieldName обязательно для заполнения';
    }
    final parsed = int.tryParse(text);
    if (parsed == null) {
      return '$fieldName должно быть целым числом';
    }
    if (parsed < min || parsed > max) {
      return '$fieldName должно быть в диапазоне от $min до $max';
    }
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Введите email';
    }
    final regex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
    if (!regex.hasMatch(text)) {
      return 'Некорректный формат email';
    }
    return null;
  }

  static String? phone(String? value, {bool required = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return required ? 'Введите номер телефона' : null;
    }
    final regex = RegExp(r'^[+0-9 ()-]{5,25}$');
    if (!regex.hasMatch(text)) {
      return 'Некорректный формат телефона (например, +7 900 123-45-67)';
    }
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Введите пароль';
    }
    if (text.length < 8) {
      return 'Пароль должен содержать минимум 8 символов';
    }
    return null;
  }

  static String? articleCode(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Введите артикул блюда';
    }
    final regex = RegExp(r'^[A-Z0-9-]{2,20}$');
    if (!regex.hasMatch(text)) {
      return 'Формат артикула: заглавные латинские буквы, цифры и дефис (напр. D-101)';
    }
    return null;
  }

  static String? promoCode(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Введите промокод';
    }
    final regex = RegExp(r'^[A-Z0-9_-]{3,30}$');
    if (!regex.hasMatch(text)) {
      return 'Только заглавные латинские буквы, цифры, _ и - (3–30 симв.)';
    }
    return null;
  }

  static String? cardNumber(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Введите номер карты';
    }
    final regex = RegExp(r'^BF-[0-9]{4}$');
    if (!regex.hasMatch(text)) {
      return 'Формат номера карты: BF-XXXX (например, BF-1024)';
    }
    return null;
  }
}
