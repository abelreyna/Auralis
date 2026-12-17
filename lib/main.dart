import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'l10n/l10n.dart';
import 'providers/account_provider.dart';
import 'providers/language_provider.dart';
import 'providers/onboarding_provider.dart';
import 'providers/radio_provider.dart';
import 'services/audio_handler.dart';
import 'services/deep_link_service.dart';
import 'services/cache_store.dart';
import 'services/device_service.dart';
import 'services/firebase_account_service.dart';
import 'services/guarded_client.dart';
import 'services/radio_api_service.dart';
import 'services/share_service.dart';
import 'services/storage_service.dart';
import 'ui/shell/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // En la versión publicada no se escribe nada en el registro del teléfono.
  if (kReleaseMode) debugPrint = (_, {wrapWidth}) {};

  const device = DeviceService();
  // Firebase empieza ya, mientras se prepara lo demás.
  final accountService = FirebaseAccountService.create();
  final (storage, install) = await (
    _openCache().then((cache) => StorageService.create(cache: cache)),
    device.installInfo(),
  ).wait;
  if (install != null) {
    await storage.syncInstall(
      installedAt: install.installedAt,
      updated: install.updated,
    );
  }
  // El idioma va primero: la notificación del audio ya usa sus textos.
  final language = LanguageProvider(storage: storage);
  // Servicio de audio en segundo plano (notificación y pantalla de bloqueo).
  final audioHandler = await RadioAudioHandler.init();

  final client = createAppClient();
  final radio = RadioProvider(
    api: RadioApiService(storage: storage, client: client),
    storage: storage,
    player: audioHandler,
    device: device,
  );
  // Cuenta (opcional): guarda las favoritas en la nube.
  // Sin la configuración de Firebase la app funciona igual, sin cuenta.
  final account = AccountProvider(service: await accountService, radio: radio)
    ..start();

  // Se escucha desde el arranque para no perder el enlace con el que se abrió
  // la app (por ejemplo, una emisora compartida por WhatsApp).
  DeepLinkService().listen(radio.handleDeepLink);
  unawaited(radio.loadStations());
  unawaited(radio.loadCountries());
  unawaited(radio.loadLogos());
  unawaited(radio.loadBlocklist());
  // Nombres de los países en el idioma de la app, y de nuevo si cambia.
  unawaited(radio.loadCountryNames(language.languageCode));
  language.addListener(
    () => unawaited(radio.loadCountryNames(language.languageCode)),
  );

  runApp(
    AuralisApp(
      provider: radio,
      language: language,
      account: account,
      onboarding: OnboardingProvider(storage: storage),
      shareService: ShareService(),
      device: device,
    ),
  );
}

/// Caché en la carpeta que Android reserva para eso.
Future<CacheStore> _openCache() async {
  try {
    final directory = await getApplicationCacheDirectory();
    return FileCacheStore(Directory('${directory.path}/respuestas'));
  } on Object {
    return MemoryCacheStore();
  }
}

/// El único cliente de red de la app. Las emisoras las abre su reproductor;
/// todo lo demás pasa por aquí, con sus límites.
GuardedClient createAppClient() => GuardedClient(
  allowedHosts: {
    ...AppConstants.radioBrowserHosts,
    'raw.githubusercontent.com',
  },
);

class AuralisApp extends StatelessWidget {
  const AuralisApp({
    super.key,
    required this.provider,
    required this.language,
    required this.account,
    required this.onboarding,
    required this.shareService,
    this.device = const DeviceService(),
  });

  final RadioProvider provider;
  final LanguageProvider language;
  final AccountProvider account;
  final OnboardingProvider onboarding;
  final ShareService shareService;
  final DeviceService device;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<RadioProvider>.value(value: provider),
        ChangeNotifierProvider<LanguageProvider>.value(value: language),
        ChangeNotifierProvider<AccountProvider>.value(value: account),
        ChangeNotifierProvider<OnboardingProvider>.value(value: onboarding),
        Provider<ShareService>.value(value: shareService),
        Provider<DeviceService>.value(value: device),
      ],
      child: Selector2<RadioProvider, LanguageProvider, (ThemeMode, Locale)>(
        selector: (_, provider, language) =>
            (provider.themeMode, language.locale),
        builder: (context, settings, _) => MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.$1,
          locale: settings.$2,
          supportedLocales: AppLocalizations.supportedLocales,
          // Los textos de Material vienen de material_ui (los de
          // flutter_localizations ya no sirven para sus widgets).
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const AppShell(),
        ),
      ),
    );
  }
}
