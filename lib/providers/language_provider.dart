import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../l10n/l10n.dart';
import '../services/storage_service.dart';

/// Idioma de la app. En modo automático se usa el idioma del teléfono si la
/// app lo tiene (si no, inglés); el usuario puede elegir otro en Ajustes.
class LanguageProvider extends ChangeNotifier with WidgetsBindingObserver {
  LanguageProvider({
    required StorageService storage,
    List<Locale> Function()? systemLocales,
  })  : _storage = storage,
        _systemLocales =
            systemLocales ?? (() => PlatformDispatcher.instance.locales),
        _choice = _supportedOrNull(storage.getLanguage()) {
    _apply();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Idiomas de la app, con su nombre en ese mismo idioma.
  static const Map<String, String> languages = {
    'es': 'Español',
    'en': 'English',
    'pt': 'Português',
  };

  /// Idioma para los teléfonos con un idioma que la app no tiene.
  static const String fallbackLanguage = 'en';

  final StorageService _storage;
  final List<Locale> Function() _systemLocales;
  String? _choice;
  Locale _locale = const Locale('es');

  /// Idioma elegido por el usuario; `null` en modo automático.
  String? get choice => _choice;
  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;

  /// Idioma que se usa en modo automático.
  String get systemLanguage {
    for (final locale in _systemLocales()) {
      if (languages.containsKey(locale.languageCode)) {
        return locale.languageCode;
      }
    }
    return fallbackLanguage;
  }

  /// [code] `null` vuelve al modo automático.
  Future<void> setLanguage(String? code) async {
    final choice = _supportedOrNull(code);
    if (choice == _choice) return;
    _choice = choice;
    _apply();
    notifyListeners();
    await _storage.saveLanguage(choice);
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (_choice != null) return;
    final previous = _locale;
    _apply();
    if (_locale != previous) notifyListeners();
  }

  void _apply() {
    _locale = Locale(_choice ?? systemLanguage);
    appStrings = lookupAppLocalizations(_locale);
  }

  static String? _supportedOrNull(String? code) =>
      languages.containsKey(code) ? code : null;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
