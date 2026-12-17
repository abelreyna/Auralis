// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get tabHome => 'Início';

  @override
  String get tabSearch => 'Buscar';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get lightMode => 'Modo claro';

  @override
  String get darkMode => 'Modo escuro';

  @override
  String get retry => 'Tentar de novo';

  @override
  String get cancel => 'Cancelar';

  @override
  String get clear => 'Limpar';

  @override
  String get clearFilters => 'Limpar filtros';

  @override
  String get seeAll => 'Ver tudo';

  @override
  String get close => 'Fechar';

  @override
  String get play => 'Reproduzir';

  @override
  String get pause => 'Pausar';

  @override
  String get stop => 'Parar';

  @override
  String get previousStation => 'Rádio anterior';

  @override
  String get nextStation => 'Próxima rádio';

  @override
  String get randomStation => 'Rádio aleatória';

  @override
  String get next => 'Próxima';

  @override
  String get save => 'Salvar';

  @override
  String get delete => 'Excluir';

  @override
  String get create => 'Criar';

  @override
  String get liveBadge => 'AO VIVO';

  @override
  String get liveShort => 'AO VIVO';

  @override
  String get stationsLoadError => 'Não foi possível carregar as rádios';

  @override
  String get checkConnection =>
      'Verifique sua conexão com a internet e tente de novo.';

  @override
  String get liveRadios => 'Rádios ao Vivo';

  @override
  String stationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rádios',
      one: '1 rádio',
    );
    return '$_temp0';
  }

  @override
  String get allStations => 'Todas as rádios';

  @override
  String catalogProgress(int loaded, int total) {
    return 'Foram carregadas $loaded das $total rádios do catálogo, começando pelas mais ouvidas. As repetidas aparecem uma só vez.';
  }

  @override
  String get loadMoreStations => 'Carregar mais rádios';

  @override
  String get loadMoreFailed =>
      'Não foi possível carregar mais rádios. Verifique sua conexão.';

  @override
  String get surpriseTitle => 'Rádio surpresa';

  @override
  String get surpriseHint => 'Uma ao acaso de qualquer parte do mundo';

  @override
  String get surpriseFinding => 'Procurando uma rádio…';

  @override
  String get surpriseFailed =>
      'Nenhuma rádio foi encontrada. Verifique sua conexão.';

  @override
  String get noResults => 'Nenhum resultado';

  @override
  String get noStationsMatch => 'Nenhuma rádio corresponde à sua busca.';

  @override
  String get offlineNotice =>
      'Mostrando só o catálogo principal. Deslize para baixo para recarregar todas as rádios.';

  @override
  String get recentlyPlayed => 'Ouvidas recentemente';

  @override
  String get allRegions => 'Todas as regiões';

  @override
  String get noFavoritesYet =>
      'Você ainda não tem favoritas. Toque no coração de uma rádio para tê-la sempre à mão.';

  @override
  String get nowListening => 'Ouvindo agora';

  @override
  String get shareStation => 'Compartilhar rádio';

  @override
  String get addFavorite => 'Adicionar aos favoritos';

  @override
  String get removeFavorite => 'Remover dos favoritos';

  @override
  String get stationPlayError => 'Não foi possível reproduzir a rádio.';

  @override
  String get reconnecting => 'Sem sinal. Reconectando…';

  @override
  String get keepListening => 'Continuar ouvindo';

  @override
  String get suggestStation => 'Sugerir esta rádio';

  @override
  String get suggestStationHint =>
      'Não está no catálogo mundial. Sugira e tentaremos adicioná-la.';

  @override
  String get suggestStationSubject => 'Sugestão de rádio';

  @override
  String suggestStationMail(String name) {
    return 'Rádio: $name\nCidade ou país:\nOnde você a ouve (site ou rede social), se souber:\n';
  }

  @override
  String get connecting => 'Conectando…';

  @override
  String get paused => 'Pausada';

  @override
  String get connectFailedTapRetry =>
      'Não foi possível conectar · toque para tentar de novo';

  @override
  String get sleepTimer => 'Timer para desligar';

  @override
  String sleepTimerEndsIn(String time) {
    return 'Desliga em $time';
  }

  @override
  String get sleepTimerTitle => 'Desligar a rádio em…';

  @override
  String minutes(int minutes) {
    return '$minutes minutos';
  }

  @override
  String get cancelSleepTimer => 'Cancelar timer';

  @override
  String get shuffle => 'Aleatório';

  @override
  String get rename => 'Renomear';

  @override
  String get stationSearchHint => 'Buscar por nome ou frequência';

  @override
  String get clearSearch => 'Limpar busca';

  @override
  String get radioSearchTip =>
      'Digite o nome ou a frequência de uma rádio, ou escolha um gênero ou uma região. As rádios que você ouvir aparecerão aqui.';

  @override
  String get voiceSearch => 'Buscar por voz';

  @override
  String get voicePromptRadio => 'Diga o nome de uma rádio';

  @override
  String get voiceUnavailable =>
      'A busca por voz não está disponível neste celular.';

  @override
  String get settings => 'Ajustes';

  @override
  String get appearance => 'Aparência';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get language => 'Idioma';

  @override
  String get languageAndCountry => 'Idioma e país';

  @override
  String get automatic => 'Automático';

  @override
  String automaticWith(String value) {
    return 'Automático · $value';
  }

  @override
  String get languageAutomaticHint => 'O idioma do seu celular';

  @override
  String get wholeWorld => 'Mundo todo';

  @override
  String get searchWorldwide => 'Buscar no mundo todo';

  @override
  String get searchWorldwideHint => 'Encontre rádios de qualquer país';

  @override
  String get wholeWorldHint => 'Rádios de todos os países juntas';

  @override
  String get radioCountry => 'País das rádios';

  @override
  String get yourCountry => 'Seu país';

  @override
  String yourCountryWith(String country) {
    return 'Seu país · $country';
  }

  @override
  String get yourCountryHint =>
      'O app sempre abre com este país. Mude-o em Ajustes.';

  @override
  String get homeCountryHint =>
      'O Auralis sempre abrirá com as rádios deste país. No Início você pode explorar outros sem mudá-lo.';

  @override
  String get countryAutomaticHint => 'Segundo a rede ou o chip do seu celular';

  @override
  String get chooseCountry => 'Escolha um país';

  @override
  String get searchCountry => 'Buscar país';

  @override
  String get noCountries => 'Não foi possível carregar a lista de países.';

  @override
  String get shareApp => 'Compartilhar o app';

  @override
  String get privacyPolicy => 'Política de privacidade';

  @override
  String get about => 'Sobre';

  @override
  String get aboutLegalese =>
      'O Auralis é um diretório independente de rádios: não representa nenhuma rádio nem é afiliado a elas. Os nomes, logos e transmissões pertencem aos seus donos.';

  @override
  String couldNotOpen(String url) {
    return 'Não foi possível abrir $url';
  }

  @override
  String get sharedStationUnavailable =>
      'A rádio compartilhada não está mais disponível.';

  @override
  String stationConnectError(String name) {
    return 'Não foi possível conectar a $name. Verifique sua conexão ou tente outra rádio.';
  }

  @override
  String get theStation => 'a rádio';

  @override
  String get notificationChannelName => 'Reprodução de rádio';

  @override
  String get notificationChannelDescription =>
      'Controles da rádio que você está ouvindo';

  @override
  String shareStationText(
    String details,
    String app,
    String link,
    String links,
  ) {
    return 'Estou ouvindo $details no $app 📻\nAbra no app: $link\n\nAinda não tem o app? Baixe grátis:\n$links';
  }

  @override
  String shareAppText(String app, String links) {
    return 'Ouça rádios ao vivo do seu país e do mundo com o $app 📻\n\n$links';
  }

  @override
  String get genreNews => 'Notícias';

  @override
  String get genreSports => 'Esportes';

  @override
  String get genreReligious => 'Religiosa';

  @override
  String get genreCumbia => 'Cumbia';

  @override
  String get genreSalsa => 'Salsa';

  @override
  String get genreFolk => 'Folclore';

  @override
  String get genreUrban => 'Urbano';

  @override
  String get genreBallads => 'Baladas';

  @override
  String get genreLatin => 'Latina';

  @override
  String get genreClassical => 'Clássica';

  @override
  String get genreJazz => 'Jazz e blues';

  @override
  String get genreCountry => 'Country';

  @override
  String get genreElectronic => 'Eletrônica';

  @override
  String get genreRockPop => 'Rock & Pop';

  @override
  String get genreVaried => 'Variada';

  @override
  String get tabFavorites => 'Favoritos';

  @override
  String get myFavorites => 'Meus favoritos';

  @override
  String get noFavoritesTitle => 'Sua lista está vazia';

  @override
  String get exploreRadios => 'Explorar rádios';

  @override
  String addedToFavorites(String name) {
    return '$name está em Meus favoritos';
  }

  @override
  String get view => 'Ver';

  @override
  String get radioGenres => 'Gêneros';

  @override
  String get developedBy => 'Desenvolvido por';

  @override
  String get developerTitle => 'Engenheiro Industrial';

  @override
  String get supportContact => 'Suporte e contato';

  @override
  String get supportHint => 'Escreva-me com qualquer dúvida sobre o app.';

  @override
  String versionLabel(String version) {
    return 'Versão $version';
  }

  @override
  String get licenses => 'Licenças';

  @override
  String get account => 'Conta';

  @override
  String get myAccount => 'Minha conta';

  @override
  String get signInWithGoogle => 'Continuar com o Google';

  @override
  String get accountBenefitsTitle => 'Suas rádios em todos os seus celulares';

  @override
  String get accountBenefits =>
      'Entre e suas rádios favoritas ficam salvas na sua conta. Entre em outro telefone e elas estarão prontas.';

  @override
  String get syncSynced => 'Sincronizado';

  @override
  String get syncSyncing => 'Sincronizando…';

  @override
  String get syncError =>
      'Não sincronizado. Vai tentar de novo na próxima alteração.';

  @override
  String get profile => 'Perfil';

  @override
  String get firstName => 'Nome';

  @override
  String get lastName => 'Sobrenome';

  @override
  String get email => 'E-mail';

  @override
  String memberSince(String date) {
    return 'Membro desde $date';
  }

  @override
  String get changePhoto => 'Alterar foto';

  @override
  String get chooseFromGallery => 'Escolher da galeria';

  @override
  String get useGooglePhoto => 'Usar a foto do Google';

  @override
  String get profileSaved => 'Perfil salvo';

  @override
  String get savedInAccount => 'Salvo na sua conta';

  @override
  String favoriteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rádios favoritas',
      one: '1 rádio favorita',
    );
    return '$_temp0';
  }

  @override
  String get signOut => 'Sair';

  @override
  String get signOutTitle => 'Sair da conta?';

  @override
  String get signOutMessage =>
      'Suas favoritas continuam salvas na sua conta. Também removemos deste celular?';

  @override
  String get signOutKeep => 'Manter aqui';

  @override
  String get signOutClear => 'Remover';

  @override
  String get deleteAccount => 'Excluir conta';

  @override
  String get deleteAccountTitle => 'Excluir sua conta?';

  @override
  String get deleteAccountMessage =>
      'Seu perfil e tudo o que está salvo na nuvem serão excluídos para sempre. O que está neste celular continua. Não dá para desfazer.';

  @override
  String get accountDeleted => 'Sua conta foi excluída';

  @override
  String signedInAs(String name) {
    return 'Olá, $name! Suas rádios favoritas já ficam salvas na sua conta.';
  }

  @override
  String get signInNetworkError => 'Sem conexão com a internet. Tente de novo.';

  @override
  String get signInConfigError =>
      'O Google não reconhece esta versão do app. Instale pelo Google Play.';

  @override
  String get accountActionFailed =>
      'Não foi possível concluir. Verifique sua conexão e tente de novo.';

  @override
  String get accountDataNote =>
      'Guardamos seu nome, idade, e-mail, foto e rádios favoritas só para a sua conta e para sincronizá-los entre seus telefones. Você pode excluir a conta quando quiser.';

  @override
  String get accountPhoto => 'Foto do perfil';

  @override
  String tourProgress(int current, int total) {
    return '$current de $total';
  }

  @override
  String get tourNext => 'Próximo';

  @override
  String get tourSkip => 'Pular';

  @override
  String get tourFinish => 'Pronto';

  @override
  String get tourWelcomeTitle => 'Vamos te mostrar o app';

  @override
  String get tourWelcomeBody =>
      'Um passeio rápido por cada botão. Toque em \"Próximo\" para avançar ou em \"Pular\" se já conhece.';

  @override
  String get tourAccountTitle => 'Sua conta';

  @override
  String get tourAccountBody =>
      'Sua foto: aqui você troca a foto e o nome, e vê que suas rádios favoritas estão salvas na sua conta.';

  @override
  String get tourAccountSignedOutBody =>
      'Entre aqui com o Google ou com seu e-mail para salvar suas rádios favoritas e tê-las em qualquer telefone.';

  @override
  String get tourCountryTitle => 'País das rádios';

  @override
  String get tourCountryBody =>
      'Este botão escolhe de que país são as rádios: o seu, qualquer outro ou “Mundo todo”. O app sempre abre com o seu, que você muda em Ajustes.';

  @override
  String get tourLiveTitle => 'Rádios ao vivo';

  @override
  String get tourLiveBody =>
      'Toque em uma rádio para ouvir. Ela continua tocando mesmo se você bloquear o celular, e você controla pela notificação. Gosta de dormir ouvindo? No player você programa o temporizador e ela desliga sozinha.';

  @override
  String get tourRandomTitle => 'Rádios ao acaso';

  @override
  String get tourRandomBody =>
      'Não sabe o que ouvir? Toque aqui e toca uma rádio de qualquer parte do mundo. No player, as setas cruzadas tocam outra ao acaso, e com as outras setas você vai para a anterior ou a próxima.';

  @override
  String get tourVoiceTitle => 'Buscar e por voz';

  @override
  String get tourVoiceBody =>
      'Aqui você busca uma rádio: digite ou toque no microfone e fale em voz alta. Também estão os gêneros, as regiões e as rádios que você ouviu há pouco.';

  @override
  String get tourLibraryTitle => 'Favoritos';

  @override
  String get tourLibraryBody =>
      'Esta aba guarda suas rádios favoritas. Toque no coração de uma rádio para adicioná-la.';

  @override
  String get tourSettingsTitle => 'Ajustes';

  @override
  String get tourSettingsBody =>
      'Tema claro ou escuro, idioma, país, sua conta e este manual, caso queira ver de novo.';

  @override
  String get tourDoneTitle => 'Tudo pronto!';

  @override
  String get tourDoneBody =>
      'Se você entrar, suas rádios favoritas ficam salvas na nuvem e estarão prontas em outro celular. Este passeio está em Ajustes → Manual do usuário.';

  @override
  String get tourDoneBodyNoAccount =>
      'Você já conhece o principal. Este passeio está em Ajustes → Manual do usuário.';

  @override
  String welcomeTitle(String appName) {
    return 'Boas-vindas ao $appName';
  }

  @override
  String get welcomeSubtitle =>
      'As rádios do seu país e do mundo, em um só lugar.';

  @override
  String get welcomeRadiosTitle => 'Rádios ao vivo';

  @override
  String get welcomeRadiosBody =>
      'Continuam tocando com a tela apagada ou enquanto você usa outro app.';

  @override
  String get welcomeCloudTitle => 'Em todos os seus celulares';

  @override
  String get welcomeCloudBody =>
      'Entre e suas rádios favoritas ficam salvas na sua conta, te esperando em qualquer celular.';

  @override
  String get notNow => 'Agora não';

  @override
  String get getStarted => 'Começar';

  @override
  String get userManual => 'Manual do usuário';

  @override
  String get replayTour => 'Ver o passeio de novo';

  @override
  String get manualIntro =>
      'Tudo o que você pode fazer no Auralis. Se preferir, o passeio guiado mostra cada botão na tela.';

  @override
  String get manualRadiosTitle => 'Rádios ao vivo';

  @override
  String get manualRadiosBody =>
      'No Início, toque em qualquer rádio para ouvir. Ela continua tocando se você sair do app ou apagar a tela, e você pausa ou para pela notificação. Puxe a lista para baixo para atualizá-la. “Rádio surpresa” toca uma ao acaso de qualquer parte do mundo.';

  @override
  String get manualCountryTitle => 'Países, gêneros e regiões';

  @override
  String get manualCountryBody =>
      'Em Início, o botão com a bandeira permite explorar as rádios de outros países. Com “Mundo todo”, Buscar encontra rádios de qualquer país. O app sempre abre com o seu país, que você escolhe em Ajustes. Com “Rádio surpresa” toca uma ao acaso de qualquer parte do mundo. Em Buscar, gêneros e regiões filtram as rádios; toque de novo para tirar.';

  @override
  String get manualSearchTitle => 'Busca e busca por voz';

  @override
  String get manualSearchBody =>
      'Em Buscar digite o nome ou a frequência de uma rádio, ou toque no microfone e fale em voz alta. Antes de buscar você vê os gêneros, as regiões e as rádios que ouviu há pouco.';

  @override
  String get manualFavoritesTitle => 'Meus favoritos';

  @override
  String get manualFavoritesBody =>
      'Toque no coração de uma rádio para salvá-la. Você as encontra na aba Favoritos.';

  @override
  String get manualPlayerTitle => 'Player e temporizador';

  @override
  String get manualPlayerBody =>
      'Toque no player de baixo para abri-lo. Com as setas você vai para a rádio anterior ou a próxima da lista, e com as setas cruzadas toca uma aleatória. De lá você também compartilha a rádio, marca como favorita ou ativa o timer para que desligue sozinha.';

  @override
  String get manualAccountTitle => 'Sua conta';

  @override
  String get manualAccountBody =>
      'Entre com o Google ou crie uma conta com seu e-mail para salvar suas rádios favoritas. Em outro telefone, entre com a mesma conta e elas estarão prontas. Em Minha conta você troca a foto, o nome e a idade, sai ou exclui a conta.';

  @override
  String get manualSettingsTitle => 'Ajustes';

  @override
  String get manualSettingsBody =>
      'Tema claro ou escuro, idioma, país das rádios, compartilhar o app, política de privacidade e Sobre, com o contato de suporte.';

  @override
  String get signIn => 'Entrar';

  @override
  String get signUp => 'Criar conta';

  @override
  String get continueWithEmail => 'Continuar com e-mail';

  @override
  String get signUpSubtitle =>
      'Preencha seus dados. Enviaremos um e-mail para confirmar que é seu.';

  @override
  String get signInSubtitle =>
      'Entre com o e-mail e a senha da sua conta do Auralis.';

  @override
  String get age => 'Idade';

  @override
  String get password => 'Senha';

  @override
  String get confirmPassword => 'Repita a senha';

  @override
  String get passwordHint => 'Pelo menos 10 caracteres, com letras e números';

  @override
  String get showPassword => 'Mostrar senha';

  @override
  String get hidePassword => 'Ocultar senha';

  @override
  String get forgotPassword => 'Esqueci minha senha';

  @override
  String get passwordResetSent =>
      'Se houver uma conta com esse e-mail, você receberá uma mensagem para trocar a senha. Confira também o spam.';

  @override
  String get haveAccount => 'Já tenho conta';

  @override
  String get noAccountYet => 'Ainda não tenho conta';

  @override
  String get signUpLegal =>
      'Ao criar a conta, você aceita os Termos de Serviço e a Política de Privacidade.';

  @override
  String get termsOfService => 'Termos de Serviço';

  @override
  String get fieldRequired => 'Preencha este campo';

  @override
  String get fieldNameTooShort => 'Escreva pelo menos 2 letras';

  @override
  String get fieldNameTooLong => 'No máximo 40 letras';

  @override
  String get fieldNameInvalid => 'Use apenas letras, sem números nem símbolos';

  @override
  String get fieldEmailInvalid =>
      'Escreva um e-mail válido, como nome@email.com';

  @override
  String get fieldAgeInvalid => 'Escreva sua idade em anos, só com números';

  @override
  String get fieldAgeTooYoung => 'Você precisa ter pelo menos 13 anos';

  @override
  String get fieldPasswordTooShort => 'Use pelo menos 10 caracteres';

  @override
  String get fieldPasswordTooLong => 'No máximo 128 caracteres';

  @override
  String get fieldPasswordNeedsBoth => 'Combine letras e números';

  @override
  String get fieldPasswordTooEasy =>
      'Fácil de adivinhar. Não use seu nome, seu e-mail nem sequências como 12345';

  @override
  String get fieldPasswordsDiffer => 'As senhas não são iguais';

  @override
  String get wrongCredentials => 'O e-mail ou a senha não estão corretos.';

  @override
  String get emailInUse =>
      'Não foi possível criar a conta com esse e-mail. Se já tem uma, entre ou use o Google.';

  @override
  String get weakPassword => 'Escolha uma senha mais difícil de adivinhar.';

  @override
  String get tooManyAttempts =>
      'Muitas tentativas. Espere alguns minutos e tente de novo.';

  @override
  String get emailSignInUnavailable =>
      'O cadastro com e-mail ainda não está disponível. Use o Google por enquanto.';

  @override
  String get verifyEmailTitle => 'Confirme seu e-mail';

  @override
  String get verifyEmailBody =>
      'Abra o link que enviamos. Até lá, suas favoritas ficam só neste telefone.';

  @override
  String get verifyEmailDone => 'Já confirmei';

  @override
  String get verifyEmailResend => 'Enviar de novo';

  @override
  String get verifyEmailSent => 'Enviamos outro e-mail. Confira também o spam.';

  @override
  String get verifyEmailWait => 'Espere um minuto antes de pedir outro e-mail.';

  @override
  String get verifyEmailPending =>
      'Ainda não está confirmado. Abra o link do e-mail e tente de novo.';

  @override
  String get verifyEmailConfirmed =>
      'E-mail confirmado. Suas favoritas já são salvas na sua conta.';

  @override
  String get syncFull =>
      'Sua lista é grande demais para a conta. Remova algumas favoritas para sincronizar de novo.';

  @override
  String get deleteAccountPassword => 'Escreva sua senha para confirmar';

  @override
  String get welcomeWorldTitle => 'Do Peru e do mundo';

  @override
  String get welcomeWorldBody =>
      'Explore outros países, busque por gênero ou região e deixe a “Rádio surpresa” escolher por você.';

  @override
  String get tourNewsTitle => 'O Auralis agora é só rádio';

  @override
  String get tourNewsBody =>
      'A seção de música saiu: agora tudo gira em torno das rádios ao vivo. Suas rádios favoritas continuam aqui.';

  @override
  String get stationOwnerTitle => 'É a sua rádio?';

  @override
  String get stationOwnerBody =>
      'O Auralis é independente e só aponta para a transmissão pública de cada rádio, sem gravá-la nem modificá-la.\n\nSe você representa uma rádio, escreva para corrigir os dados ou retirá-la do app. Informe seu cargo e um contato oficial para confirmarmos.';

  @override
  String get writeEmail => 'Escrever e-mail';

  @override
  String get stationOwnerSubject => 'Solicitação sobre uma rádio no Auralis';

  @override
  String stationOwnerMail(String station, String id) {
    return 'Rádio: $station\nReferência: $id\n\nO que solicito (corrigir dados ou retirar a rádio):\n\nMeu nome e cargo:\n\nContato oficial da rádio:\n';
  }
}
