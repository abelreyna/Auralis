// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get tabHome => 'Inicio';

  @override
  String get tabSearch => 'Buscar';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get lightMode => 'Modo claro';

  @override
  String get darkMode => 'Modo oscuro';

  @override
  String get retry => 'Reintentar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get clear => 'Limpiar';

  @override
  String get clearFilters => 'Limpiar filtros';

  @override
  String get seeAll => 'Ver todo';

  @override
  String get close => 'Cerrar';

  @override
  String get play => 'Reproducir';

  @override
  String get pause => 'Pausar';

  @override
  String get stop => 'Detener';

  @override
  String get previousStation => 'Radio anterior';

  @override
  String get nextStation => 'Radio siguiente';

  @override
  String get randomStation => 'Radio al azar';

  @override
  String get next => 'Siguiente';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get create => 'Crear';

  @override
  String get liveBadge => 'EN VIVO';

  @override
  String get liveShort => 'LIVE';

  @override
  String get stationsLoadError => 'No se pudieron cargar las emisoras';

  @override
  String get checkConnection =>
      'Revisa tu conexión a internet e inténtalo de nuevo.';

  @override
  String get liveRadios => 'Radios en Vivo';

  @override
  String stationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emisoras',
      one: '1 emisora',
    );
    return '$_temp0';
  }

  @override
  String get allStations => 'Todas las emisoras';

  @override
  String catalogProgress(int loaded, int total) {
    return 'Se cargaron $loaded de las $total emisoras del catálogo, empezando por las más escuchadas. Las repetidas se muestran una sola vez.';
  }

  @override
  String get loadMoreStations => 'Cargar más radios';

  @override
  String get loadMoreFailed =>
      'No se pudieron cargar más radios. Revisa tu conexión.';

  @override
  String get surpriseTitle => 'Radio sorpresa';

  @override
  String get surpriseHint => 'Una al azar de cualquier parte del mundo';

  @override
  String get surpriseFinding => 'Buscando una radio…';

  @override
  String get surpriseFailed =>
      'No se encontró ninguna radio. Revisa tu conexión.';

  @override
  String get noResults => 'Sin resultados';

  @override
  String get noStationsMatch =>
      'No hay emisoras que coincidan con tu búsqueda.';

  @override
  String get offlineNotice =>
      'Mostrando solo el catálogo principal. Desliza hacia abajo para volver a cargar todas las emisoras.';

  @override
  String get recentlyPlayed => 'Escuchado recientemente';

  @override
  String get allRegions => 'Todas las regiones';

  @override
  String get noFavoritesYet =>
      'Aún no tienes favoritas. Toca el corazón de una emisora para tenerla siempre a mano.';

  @override
  String get nowListening => 'Escuchando ahora';

  @override
  String get shareStation => 'Compartir emisora';

  @override
  String get addFavorite => 'Agregar a favoritos';

  @override
  String get removeFavorite => 'Quitar de favoritos';

  @override
  String get stationPlayError => 'No se pudo reproducir la emisora.';

  @override
  String get reconnecting => 'Sin señal. Reconectando…';

  @override
  String get keepListening => 'Seguir escuchando';

  @override
  String get suggestStation => 'Sugerir esta radio';

  @override
  String get suggestStationHint =>
      'No está en el catálogo mundial. Sugiérela y trataremos de agregarla.';

  @override
  String get suggestStationSubject => 'Sugerencia de radio';

  @override
  String suggestStationMail(String name) {
    return 'Radio: $name\nCiudad o país:\nDónde la escuchas (página web o red social), si lo sabes:\n';
  }

  @override
  String get connecting => 'Conectando…';

  @override
  String get paused => 'En pausa';

  @override
  String get connectFailedTapRetry =>
      'No se pudo conectar · toca para reintentar';

  @override
  String get sleepTimer => 'Temporizador de apagado';

  @override
  String sleepTimerEndsIn(String time) {
    return 'Se apagará en $time';
  }

  @override
  String get sleepTimerTitle => 'Apagar la radio en…';

  @override
  String minutes(int minutes) {
    return '$minutes minutos';
  }

  @override
  String get cancelSleepTimer => 'Cancelar temporizador';

  @override
  String get shuffle => 'Aleatorio';

  @override
  String get rename => 'Cambiar nombre';

  @override
  String get stationSearchHint => 'Buscar por nombre o frecuencia';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get radioSearchTip =>
      'Escribe el nombre o la frecuencia de una radio, o elige un género o una región. Las radios que escuches aparecerán aquí.';

  @override
  String get voiceSearch => 'Buscar por voz';

  @override
  String get voicePromptRadio => 'Di el nombre de una emisora';

  @override
  String get voiceUnavailable =>
      'La búsqueda por voz no está disponible en este teléfono.';

  @override
  String get settings => 'Ajustes';

  @override
  String get appearance => 'Apariencia';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get language => 'Idioma';

  @override
  String get languageAndCountry => 'Idioma y país';

  @override
  String get automatic => 'Automático';

  @override
  String automaticWith(String value) {
    return 'Automático · $value';
  }

  @override
  String get languageAutomaticHint => 'El idioma de tu teléfono';

  @override
  String get wholeWorld => 'Todo el mundo';

  @override
  String get searchWorldwide => 'Buscar en todo el mundo';

  @override
  String get searchWorldwideHint => 'Encuentra radios de cualquier país';

  @override
  String get wholeWorldHint => 'Radios de todos los países juntos';

  @override
  String get radioCountry => 'País de las radios';

  @override
  String get yourCountry => 'Tu país';

  @override
  String yourCountryWith(String country) {
    return 'Tu país · $country';
  }

  @override
  String get yourCountryHint =>
      'La app siempre abre con este país. Cámbialo en Ajustes.';

  @override
  String get homeCountryHint =>
      'Auralis siempre abrirá con las radios de este país. Desde Inicio puedes explorar otros sin cambiarlo.';

  @override
  String get countryAutomaticHint => 'Según la red o el chip de tu teléfono';

  @override
  String get chooseCountry => 'Elige un país';

  @override
  String get searchCountry => 'Buscar país';

  @override
  String get noCountries => 'No se pudo cargar la lista de países.';

  @override
  String get shareApp => 'Compartir la app';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get about => 'Acerca de';

  @override
  String get aboutLegalese =>
      'Auralis es un directorio independiente de radios: no representa a ninguna emisora ni está afiliada a ellas. Los nombres, logos y transmisiones pertenecen a sus dueños.';

  @override
  String couldNotOpen(String url) {
    return 'No se pudo abrir $url';
  }

  @override
  String get sharedStationUnavailable =>
      'La emisora compartida ya no está disponible.';

  @override
  String stationConnectError(String name) {
    return 'No se pudo conectar con $name. Revisa tu conexión o intenta con otra emisora.';
  }

  @override
  String get theStation => 'la emisora';

  @override
  String get notificationChannelName => 'Reproducción de radio';

  @override
  String get notificationChannelDescription =>
      'Controles de la emisora que se está escuchando';

  @override
  String shareStationText(
    String details,
    String app,
    String link,
    String links,
  ) {
    return 'Estoy escuchando $details en $app 📻\nÁbrela en la app: $link\n\n¿Aún no tienes la app? Descárgala gratis:\n$links';
  }

  @override
  String shareAppText(String app, String links) {
    return 'Escucha radios en vivo de tu país y del mundo con $app 📻\n\n$links';
  }

  @override
  String get genreNews => 'Noticias';

  @override
  String get genreSports => 'Deportes';

  @override
  String get genreReligious => 'Religiosa';

  @override
  String get genreCumbia => 'Cumbia';

  @override
  String get genreSalsa => 'Salsa';

  @override
  String get genreFolk => 'Folklore';

  @override
  String get genreUrban => 'Urbano';

  @override
  String get genreBallads => 'Baladas';

  @override
  String get genreLatin => 'Latina';

  @override
  String get genreClassical => 'Clásica';

  @override
  String get genreJazz => 'Jazz y blues';

  @override
  String get genreCountry => 'Country';

  @override
  String get genreElectronic => 'Electrónica';

  @override
  String get genreRockPop => 'Rock & Pop';

  @override
  String get genreVaried => 'Variado';

  @override
  String get tabFavorites => 'Favoritos';

  @override
  String get myFavorites => 'Mis favoritos';

  @override
  String get noFavoritesTitle => 'Tu lista está vacía';

  @override
  String get exploreRadios => 'Explorar radios';

  @override
  String addedToFavorites(String name) {
    return '$name está en Mis favoritos';
  }

  @override
  String get view => 'Ver';

  @override
  String get radioGenres => 'Géneros';

  @override
  String get developedBy => 'Desarrollada por';

  @override
  String get developerTitle => 'Ingeniero Industrial';

  @override
  String get supportContact => 'Soporte y contacto';

  @override
  String get supportHint => 'Escríbeme por cualquier consulta sobre la app.';

  @override
  String versionLabel(String version) {
    return 'Versión $version';
  }

  @override
  String get licenses => 'Licencias';

  @override
  String get account => 'Cuenta';

  @override
  String get myAccount => 'Mi cuenta';

  @override
  String get signInWithGoogle => 'Continuar con Google';

  @override
  String get accountBenefitsTitle => 'Tus radios, en todos tus teléfonos';

  @override
  String get accountBenefits =>
      'Inicia sesión y tus radios favoritas se guardan en tu cuenta. Entra desde otro teléfono y las tendrás listas.';

  @override
  String get syncSynced => 'Sincronizado';

  @override
  String get syncSyncing => 'Sincronizando…';

  @override
  String get syncError =>
      'Sin sincronizar. Se reintentará con el próximo cambio.';

  @override
  String get profile => 'Perfil';

  @override
  String get firstName => 'Nombre';

  @override
  String get lastName => 'Apellido';

  @override
  String get email => 'Correo';

  @override
  String memberSince(String date) {
    return 'Miembro desde $date';
  }

  @override
  String get changePhoto => 'Cambiar foto';

  @override
  String get chooseFromGallery => 'Elegir de la galería';

  @override
  String get useGooglePhoto => 'Usar la foto de Google';

  @override
  String get profileSaved => 'Perfil guardado';

  @override
  String get savedInAccount => 'Guardado en tu cuenta';

  @override
  String favoriteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count radios favoritas',
      one: '1 radio favorita',
    );
    return '$_temp0';
  }

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get signOutTitle => '¿Cerrar sesión?';

  @override
  String get signOutMessage =>
      'Tus favoritas siguen guardadas en tu cuenta. ¿También las quitamos de este teléfono?';

  @override
  String get signOutKeep => 'Dejarlas aquí';

  @override
  String get signOutClear => 'Quitarlas';

  @override
  String get deleteAccount => 'Eliminar cuenta';

  @override
  String get deleteAccountTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountMessage =>
      'Se borrarán para siempre tu perfil y todo lo guardado en la nube. Lo que está en este teléfono se queda. No se puede deshacer.';

  @override
  String get accountDeleted => 'Tu cuenta se eliminó';

  @override
  String signedInAs(String name) {
    return '¡Hola, $name! Tus radios favoritas ya se guardan en tu cuenta.';
  }

  @override
  String get signInNetworkError =>
      'Sin conexión a internet. Inténtalo otra vez.';

  @override
  String get signInConfigError =>
      'Google no reconoce esta versión de la app. Instálala desde Google Play.';

  @override
  String get accountActionFailed =>
      'No se pudo completar. Revisa tu conexión e inténtalo otra vez.';

  @override
  String get accountDataNote =>
      'Guardamos tu nombre, edad, correo, foto y radios favoritas solo para tu cuenta y para sincronizarlos entre tus teléfonos. Puedes eliminar tu cuenta cuando quieras.';

  @override
  String get accountPhoto => 'Foto de perfil';

  @override
  String tourProgress(int current, int total) {
    return '$current de $total';
  }

  @override
  String get tourNext => 'Siguiente';

  @override
  String get tourSkip => 'Omitir';

  @override
  String get tourFinish => 'Listo';

  @override
  String get tourWelcomeTitle => 'Te mostramos la app';

  @override
  String get tourWelcomeBody =>
      'Un recorrido corto por cada botón. Toca «Siguiente» para avanzar u «Omitir» si ya la conoces.';

  @override
  String get tourAccountTitle => 'Tu cuenta';

  @override
  String get tourAccountBody =>
      'Tu foto: aquí cambias tu foto y tu nombre, y ves que tus radios favoritas están guardadas en tu cuenta.';

  @override
  String get tourAccountSignedOutBody =>
      'Aquí inicias sesión con Google o con tu correo para guardar tus radios favoritas y tenerlas en cualquier teléfono.';

  @override
  String get tourCountryTitle => 'País de las radios';

  @override
  String get tourCountryBody =>
      'Este botón elige de qué país son las radios: el tuyo, cualquier otro o «Todo el mundo». Al abrir la app vuelves siempre al tuyo, que se cambia en Ajustes.';

  @override
  String get tourLiveTitle => 'Radios en vivo';

  @override
  String get tourLiveBody =>
      'Toca una radio para escucharla. Sigue sonando aunque bloquees el celular, y la controlas desde la notificación. ¿Te duermes escuchándola? En el reproductor pones el temporizador y se apaga sola.';

  @override
  String get tourRandomTitle => 'Radios al azar';

  @override
  String get tourRandomBody =>
      '¿No sabes qué escuchar? Toca aquí y suena una radio de cualquier parte del mundo. En el reproductor, las flechas cruzadas ponen otra al azar, y con las demás flechas pasas a la anterior o a la siguiente.';

  @override
  String get tourVoiceTitle => 'Buscar y por voz';

  @override
  String get tourVoiceBody =>
      'Aquí buscas una radio: escríbela o toca el micrófono y dila en voz alta. También están los géneros, las regiones y las radios que escuchaste hace poco.';

  @override
  String get tourLibraryTitle => 'Favoritos';

  @override
  String get tourLibraryBody =>
      'Esta pestaña guarda tus radios favoritas. Toca el corazón de una radio para agregarla.';

  @override
  String get tourSettingsTitle => 'Ajustes';

  @override
  String get tourSettingsBody =>
      'Tema claro u oscuro, idioma, país, tu cuenta y este manual de usuario, por si quieres verlo otra vez.';

  @override
  String get tourDoneTitle => '¡Todo listo!';

  @override
  String get tourDoneBody =>
      'Si inicias sesión, tus radios favoritas se guardan en la nube y las tendrás listas en otro teléfono. Este recorrido está en Ajustes → Manual de usuario.';

  @override
  String get tourDoneBodyNoAccount =>
      'Ya conoces lo principal. Este recorrido está en Ajustes → Manual de usuario.';

  @override
  String welcomeTitle(String appName) {
    return 'Bienvenido a $appName';
  }

  @override
  String get welcomeSubtitle =>
      'Las radios de tu país y del mundo, en un solo lugar.';

  @override
  String get welcomeRadiosTitle => 'Radios en vivo';

  @override
  String get welcomeRadiosBody =>
      'Siguen sonando aunque apagues la pantalla o uses otra app.';

  @override
  String get welcomeCloudTitle => 'En todos tus teléfonos';

  @override
  String get welcomeCloudBody =>
      'Inicia sesión y tus radios favoritas se guardan en tu cuenta: te esperan en cualquier teléfono.';

  @override
  String get notNow => 'Ahora no';

  @override
  String get getStarted => 'Empezar';

  @override
  String get userManual => 'Manual de usuario';

  @override
  String get replayTour => 'Ver el recorrido otra vez';

  @override
  String get manualIntro =>
      'Todo lo que puedes hacer en Auralis. Si prefieres, el recorrido guiado te muestra cada botón en la pantalla.';

  @override
  String get manualRadiosTitle => 'Radios en vivo';

  @override
  String get manualRadiosBody =>
      'En Inicio, toca cualquier radio para escucharla. Sigue sonando si sales de la app o apagas la pantalla, y la pausas o la detienes desde la notificación. Desliza la lista hacia abajo para actualizarla. «Radio sorpresa» pone una al azar de cualquier parte del mundo.';

  @override
  String get manualCountryTitle => 'Países, géneros y regiones';

  @override
  String get manualCountryBody =>
      'En Inicio, el botón con la bandera te deja explorar las radios de otros países. Con «Todo el mundo», Buscar encuentra radios de cualquier país. La app siempre abre con tu país, que eliges en Ajustes. Con «Radio sorpresa» suena una al azar de cualquier parte del mundo. En Buscar, los géneros y las regiones filtran las emisoras; tócalos otra vez para quitarlos.';

  @override
  String get manualSearchTitle => 'Buscar y búsqueda por voz';

  @override
  String get manualSearchBody =>
      'En Buscar escribe el nombre o la frecuencia de una radio, o toca el micrófono y dilo en voz alta. Antes de buscar ves los géneros, las regiones y las radios que escuchaste hace poco.';

  @override
  String get manualFavoritesTitle => 'Mis favoritos';

  @override
  String get manualFavoritesBody =>
      'Toca el corazón de una radio para guardarla. Las encuentras en la pestaña Favoritos.';

  @override
  String get manualPlayerTitle => 'Reproductor y temporizador';

  @override
  String get manualPlayerBody =>
      'Toca el reproductor de abajo para abrirlo. Con las flechas pasas a la radio anterior o a la siguiente de la lista, y con las flechas cruzadas suena una al azar. Desde ahí también compartes la radio, la marcas como favorita o pones el temporizador para que se apague sola.';

  @override
  String get manualAccountTitle => 'Tu cuenta';

  @override
  String get manualAccountBody =>
      'Inicia sesión con Google o crea una cuenta con tu correo para guardar tus radios favoritas. En otro teléfono, entra con la misma cuenta y las tendrás listas. En Mi cuenta cambias tu foto, tu nombre y tu edad, cierras sesión o eliminas la cuenta.';

  @override
  String get manualSettingsTitle => 'Ajustes';

  @override
  String get manualSettingsBody =>
      'Tema claro u oscuro, idioma, país de las radios, compartir la app, política de privacidad, términos y Acerca de, con el contacto de soporte. Si una emisora es tuya, desde ahí pides cambios o su retiro.';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get signUp => 'Crear cuenta';

  @override
  String get continueWithEmail => 'Continuar con correo';

  @override
  String get signUpSubtitle =>
      'Completa tus datos. Te enviaremos un correo para confirmar que es tuyo.';

  @override
  String get signInSubtitle =>
      'Entra con el correo y la contraseña de tu cuenta de Auralis.';

  @override
  String get age => 'Edad';

  @override
  String get password => 'Contraseña';

  @override
  String get confirmPassword => 'Repite la contraseña';

  @override
  String get passwordHint => 'Al menos 10 caracteres, con letras y números';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String get forgotPassword => 'Olvidé mi contraseña';

  @override
  String get passwordResetSent =>
      'Si hay una cuenta con ese correo, te llegará un mensaje para cambiar la contraseña. Revisa también el correo no deseado.';

  @override
  String get haveAccount => 'Ya tengo cuenta';

  @override
  String get noAccountYet => 'Todavía no tengo cuenta';

  @override
  String get signUpLegal =>
      'Al crear la cuenta aceptas los Términos del Servicio y la Política de privacidad.';

  @override
  String get termsOfService => 'Términos del Servicio';

  @override
  String get fieldRequired => 'Completa este campo';

  @override
  String get fieldNameTooShort => 'Escribe al menos 2 letras';

  @override
  String get fieldNameTooLong => 'Máximo 40 letras';

  @override
  String get fieldNameInvalid => 'Usa solo letras, sin números ni símbolos';

  @override
  String get fieldEmailInvalid =>
      'Escribe un correo válido, como nombre@correo.com';

  @override
  String get fieldAgeInvalid => 'Escribe tu edad en años, solo con números';

  @override
  String get fieldAgeTooYoung => 'Debes tener al menos 13 años';

  @override
  String get fieldPasswordTooShort => 'Usa al menos 10 caracteres';

  @override
  String get fieldPasswordTooLong => 'Máximo 128 caracteres';

  @override
  String get fieldPasswordNeedsBoth => 'Combina letras y números';

  @override
  String get fieldPasswordTooEasy =>
      'Es fácil de adivinar. No uses tu nombre, tu correo ni series como 12345';

  @override
  String get fieldPasswordsDiffer => 'Las contraseñas no son iguales';

  @override
  String get wrongCredentials => 'El correo o la contraseña no son correctos.';

  @override
  String get emailInUse =>
      'No se pudo crear la cuenta con ese correo. Si ya tienes una, inicia sesión o usa Google.';

  @override
  String get weakPassword => 'Elige una contraseña más difícil de adivinar.';

  @override
  String get tooManyAttempts =>
      'Demasiados intentos. Espera unos minutos y vuelve a probar.';

  @override
  String get emailSignInUnavailable =>
      'El registro con correo todavía no está disponible. Usa Google mientras tanto.';

  @override
  String get verifyEmailTitle => 'Confirma tu correo';

  @override
  String get verifyEmailBody =>
      'Abre el enlace que te enviamos. Hasta entonces, tus favoritas se quedan solo en este teléfono.';

  @override
  String get verifyEmailDone => 'Ya lo confirmé';

  @override
  String get verifyEmailResend => 'Enviar otra vez';

  @override
  String get verifyEmailSent =>
      'Te enviamos otro correo. Revisa también el correo no deseado.';

  @override
  String get verifyEmailWait => 'Espera un minuto antes de pedir otro correo.';

  @override
  String get verifyEmailPending =>
      'Todavía no está confirmado. Abre el enlace del correo y vuelve a probar.';

  @override
  String get verifyEmailConfirmed =>
      'Correo confirmado. Tus favoritas ya se guardan en tu cuenta.';

  @override
  String get syncFull =>
      'Tu lista es muy grande para la cuenta. Quita algunas favoritas para volver a sincronizar.';

  @override
  String get deleteAccountPassword => 'Escribe tu contraseña para confirmar';

  @override
  String get welcomeWorldTitle => 'Del Perú y del mundo';

  @override
  String get welcomeWorldBody =>
      'Explora otros países, busca por género o región y deja que «Radio sorpresa» elija por ti.';

  @override
  String get tourNewsTitle => 'Auralis ahora es solo radio';

  @override
  String get tourNewsBody =>
      'Ya no incluye la sección de música: ahora todo gira en torno a las radios en vivo. Tus radios favoritas siguen igual.';

  @override
  String get stationOwnerTitle => '¿Es tu emisora?';

  @override
  String get stationOwnerBody =>
      'Auralis es independiente y solo enlaza la transmisión pública de cada emisora, sin grabarla ni modificarla.\n\nSi representas a una emisora, escríbenos para corregir sus datos o retirarla de la app. Cuéntanos tu cargo y un contacto oficial para confirmarlo.';

  @override
  String get writeEmail => 'Escribir correo';

  @override
  String get stationOwnerSubject => 'Solicitud sobre una emisora en Auralis';

  @override
  String stationOwnerMail(String station, String id) {
    return 'Emisora: $station\nReferencia: $id\n\nQué solicito (corregir datos o retirar la emisora):\n\nMi nombre y cargo:\n\nContacto oficial de la emisora:\n';
  }
}
