import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// Textos de la app en el idioma elegido.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Textos para el código que no tiene un `BuildContext` (providers, servicios
/// y notificaciones). `LanguageProvider` lo cambia junto con el idioma.
AppLocalizations appStrings = lookupAppLocalizations(const Locale('es'));

/// Nombre visible de un género de radio. Los géneros se guardan en español,
/// como en `radios_peru.json`.
String genreLabel(AppLocalizations l10n, String genre) => switch (genre) {
      'Noticias' => l10n.genreNews,
      'Deportes' => l10n.genreSports,
      'Religiosa' => l10n.genreReligious,
      'Cumbia' => l10n.genreCumbia,
      'Salsa' => l10n.genreSalsa,
      'Folklore' => l10n.genreFolk,
      'Urbano' => l10n.genreUrban,
      'Baladas' => l10n.genreBallads,
      'Latina' => l10n.genreLatin,
      'Clásica' => l10n.genreClassical,
      'Jazz' => l10n.genreJazz,
      'Country' => l10n.genreCountry,
      'Electrónica' => l10n.genreElectronic,
      'Rock & Pop' => l10n.genreRockPop,
      'Variado' => l10n.genreVaried,
      _ => genre,
    };
