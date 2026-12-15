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
  String get tabLibrary => 'Meu Mix';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get modeRadios => 'Rádios';

  @override
  String get modeMusic => 'Música';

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
  String get next => 'Próxima';

  @override
  String get previous => 'Anterior';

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
  String get youtube => 'YouTube';

  @override
  String get playlistButton => 'Playlist';

  @override
  String get stationsLoadError => 'Não foi possível carregar as rádios';

  @override
  String get checkConnection =>
      'Verifique sua conexão com a internet e tente de novo.';

  @override
  String get liveRadios => 'Rádios ao Vivo';

  @override
  String get recommended => 'Recomendados';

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
  String get missingStation => 'Falta uma rádio?';

  @override
  String get addStationTitle => 'Adicionar uma rádio';

  @override
  String get addStationBody =>
      'As rádios vêm do Radio Browser, um catálogo público ao qual qualquer pessoa pode adicionar emissoras.\n\nNo formulário (em inglês), escreva o nome, o endereço do stream, o país e as etiquetas, como “news” ou “rock”: delas sai a categoria. Quando o catálogo a publicar, ela aparecerá no Auralis ao atualizar a lista.';

  @override
  String get openRadioBrowser => 'Abrir o Radio Browser';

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
  String get yourPlaylists => 'Suas playlists';

  @override
  String get recentlyPlayed => 'Ouvidas recentemente';

  @override
  String get recentSearches => 'Buscas recentes';

  @override
  String get createFirstPlaylist => 'Crie sua primeira playlist';

  @override
  String get createFirstPlaylistHint =>
      'Busque músicas e salve-as com “+ Playlist”.';

  @override
  String get allRegions => 'Todas as regiões';

  @override
  String get allGenres => 'Todos os gêneros';

  @override
  String get newPlaylist => 'Nova playlist';

  @override
  String get playlists => 'Playlists';

  @override
  String get noPlaylistsYet =>
      'Você ainda não tem playlists. Busque músicas e toque em “+” para salvá-las.';

  @override
  String get favoriteRadios => 'Rádios favoritas';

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
  String get playlistNeedsSong =>
      '“+ Playlist” é ativado quando a rádio informa a música que está tocando.';

  @override
  String get stationPlayError => 'Não foi possível reproduzir a rádio.';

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
  String get lockScreen => 'Bloquear tela';

  @override
  String get unlockScreen => 'Desbloquear tela';

  @override
  String get holdToUnlockHint => 'Mantenha pressionado';

  @override
  String get holdLockToUnlock =>
      'Mantenha o cadeado pressionado para desbloquear';

  @override
  String get openPlayer => 'Abrir player';

  @override
  String get closeMusic => 'Fechar música';

  @override
  String get minimize => 'Minimizar';

  @override
  String get nowPlayingHeader => 'TOCANDO AGORA';

  @override
  String get shuffleOn => 'Ativar aleatório';

  @override
  String get shuffleOff => 'Desativar aleatório';

  @override
  String get shuffle => 'Aleatório';

  @override
  String get repeatList => 'Repetir a lista';

  @override
  String get repeatSong => 'Repetir a música';

  @override
  String get noRepeat => 'Não repetir';

  @override
  String get repeatThisSong => 'Repetir esta música';

  @override
  String get stopRepeating => 'Parar de repetir';

  @override
  String get youtubeMixNote =>
      'Mix do YouTube: as músicas tocam uma após a outra.';

  @override
  String get upNext => 'A seguir';

  @override
  String get addToPlaylist => 'Adicionar à playlist';

  @override
  String alreadyInPlaylist(String name) {
    return 'Já estava em “$name”';
  }

  @override
  String addedToPlaylist(String name) {
    return 'Adicionada a “$name”';
  }

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '1 música',
    );
    return '$_temp0';
  }

  @override
  String get playlistNameHint => 'Nome da playlist';

  @override
  String get defaultPlaylistName => 'Minha playlist';

  @override
  String get playingOnRadio => 'Tocando na rádio';

  @override
  String chooseRadioSong(String query) {
    return '“$query”. Escolha a música para salvá-la.';
  }

  @override
  String get songNotFoundOnYoutube =>
      'Esta música não foi encontrada no YouTube.';

  @override
  String get playlistOptions => 'Opções da playlist';

  @override
  String get rename => 'Renomear';

  @override
  String get deletePlaylist => 'Excluir playlist';

  @override
  String get deletePlaylistQuestion => 'Excluir playlist?';

  @override
  String deletePlaylistMessage(String name) {
    return '“$name” será excluída deste celular. As músicas continuam no YouTube.';
  }

  @override
  String get emptyPlaylist =>
      'Esta playlist está vazia. Busque músicas e toque em “+” para adicioná-las.';

  @override
  String get searchSongs => 'Buscar músicas';

  @override
  String get removeFromPlaylist => 'Remover da playlist';

  @override
  String get songOrArtistHint => 'Música ou artista';

  @override
  String get stationSearchHint => 'Buscar por nome ou frequência';

  @override
  String get clearSearch => 'Limpar busca';

  @override
  String get searchUnavailable => 'Busca indisponível';

  @override
  String get searchUnavailableMessage =>
      'Esta versão não tem a busca do YouTube configurada. Os mixes recomendados continuam tocando.';

  @override
  String get searchFailed => 'Não foi possível buscar';

  @override
  String get tryWith => 'Experimente';

  @override
  String get radioSearchTip =>
      'Digite o nome ou a frequência de uma rádio, ou escolha um gênero ou uma região. As rádios que você ouvir aparecerão aqui.';

  @override
  String get youtubeNote =>
      'As músicas vêm do YouTube e tocam no player dele. Ao sair do app continuam numa janela flutuante; com a tela desligada, pausam.';

  @override
  String get noSongResults => 'Tente outro nome de música ou artista.';

  @override
  String get searchResults => 'Resultados';

  @override
  String get voiceSearch => 'Buscar por voz';

  @override
  String get voicePromptMusic => 'Diga uma música ou artista';

  @override
  String get voicePromptRadio => 'Diga o nome de uma rádio';

  @override
  String get voiceUnavailable =>
      'A busca por voz não está disponível neste celular.';

  @override
  String playMix(String title) {
    return 'Reproduzir $title';
  }

  @override
  String get goToNowPlaying => 'Ir para o que está tocando';

  @override
  String get youtubeMix => 'Mix do YouTube';

  @override
  String get loadingSongs => 'Carregando músicas…';

  @override
  String get newOrderEachTime => 'ordem nova a cada vez';

  @override
  String get shuffleAndPlay => 'Embaralhar e reproduzir';

  @override
  String get noMixSongs => 'Nenhuma música foi encontrada para este mix.';

  @override
  String searchInMix(String title) {
    return 'Buscar em $title';
  }

  @override
  String filteredSongCount(int shown, int total) {
    return '$shown de $total';
  }

  @override
  String get noMixMatches =>
      'Nenhuma música desta categoria corresponde à sua busca.';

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
      'Diretório independente de rádios. Os nomes, logos e transmissões pertencem a cada rádio. A música toca no player oficial do YouTube.';

  @override
  String get youtubeMusic => 'Música do YouTube';

  @override
  String get youtubeTermsNote =>
      'Ao buscar e ouvir música você aceita os Termos de Serviço do YouTube. O Google trata esses dados conforme sua política de privacidade.';

  @override
  String get youtubeTerms => 'Termos de Serviço do YouTube';

  @override
  String get googlePrivacy => 'Política de Privacidade do Google';

  @override
  String couldNotOpen(String url) {
    return 'Não foi possível abrir $url';
  }

  @override
  String get youtubeNotConfigured =>
      'A busca de música não está disponível nesta versão. Os mixes recomendados continuam tocando.';

  @override
  String get youtubeQuotaExceeded =>
      'O limite diário de buscas do YouTube foi atingido. Tente de novo amanhã; suas playlists e os mixes continuam tocando.';

  @override
  String get youtubeKeyRejected =>
      'O YouTube não aceitou a busca. Tente mais tarde ou atualize o app.';

  @override
  String get youtubeNetwork =>
      'Não foi possível conectar ao YouTube. Verifique sua conexão.';

  @override
  String noSongsForMix(String title) {
    return 'Nenhuma música foi encontrada para $title.';
  }

  @override
  String get songUnavailableSkipping =>
      'Música indisponível; passando para a próxima…';

  @override
  String get songCannotPlay => 'Esta música não pode ser reproduzida aqui.';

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
    return 'Ouça rádios ao vivo do seu país e do mundo, e música do YouTube, com o $app 📻\n\n$links';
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
  String get genreFilterHint => 'Toque em um gênero para ver suas rádios';

  @override
  String genreSelected(String genre) {
    return '$genre, selecionado';
  }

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
  String get accountBenefitsTitle => 'Sua música em todos os seus celulares';

  @override
  String get accountBenefits =>
      'Entre e suas playlists e rádios favoritas ficam salvas na sua conta. Entre em outro telefone e elas estarão prontas.';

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
  String playlistCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return '$_temp0';
  }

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
      'Suas playlists e favoritas continuam salvas na sua conta. Também removemos deste celular?';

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
      'Seu perfil e as playlists e favoritas salvas na nuvem serão excluídos para sempre. O que está neste celular continua. Não dá para desfazer.';

  @override
  String get accountDeleted => 'Sua conta foi excluída';

  @override
  String signedInAs(String name) {
    return 'Olá, $name! Suas playlists e favoritas já ficam salvas na sua conta.';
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
      'Guardamos seu nome, idade, e-mail, foto, playlists e rádios favoritas só para a sua conta e para sincronizá-los entre seus telefones. Você pode excluir a conta quando quiser.';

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
  String get tourModeTitle => 'Rádios ou música';

  @override
  String get tourModeBody =>
      'Este botão alterna entre as rádios ao vivo e sua música do YouTube. Início, Buscar e a terceira aba mudam junto.';

  @override
  String get tourAccountTitle => 'Sua conta';

  @override
  String get tourAccountBody =>
      'Sua foto: aqui você troca a foto e o nome, e vê que suas playlists e favoritas estão salvas na sua conta.';

  @override
  String get tourAccountSignedOutBody =>
      'Entre aqui com o Google ou com seu e-mail para salvar suas playlists e favoritas na sua conta e tê-las em qualquer telefone.';

  @override
  String get tourCountryTitle => 'País das rádios';

  @override
  String get tourCountryBody =>
      'Este botão escolhe de que país são as rádios: o seu ou qualquer outro do mundo. O app sempre abre com o seu, que você muda em Ajustes.';

  @override
  String get tourLiveTitle => 'Rádios ao vivo';

  @override
  String get tourLiveBody =>
      'Toque em uma rádio para ouvir. A rádio continua tocando mesmo se você bloquear o celular, e você controla pela notificação. Gosta de dormir ouvindo? No player você programa o temporizador e ela desliga sozinha.';

  @override
  String get tourVoiceTitle => 'Buscar e por voz';

  @override
  String get tourVoiceBody =>
      'Aqui você busca uma rádio ou uma música: digite ou toque no microfone e fale em voz alta. Em Rádios também estão os gêneros, as regiões e as rádios que você ouviu há pouco.';

  @override
  String get tourLibraryTitle => 'Favoritos e Meu Mix';

  @override
  String get tourLibraryBody =>
      'Em Rádios esta aba guarda suas rádios favoritas (toque no coração de uma rádio). Em Música é Meu Mix: suas playlists e o que você ouviu.';

  @override
  String get tourSettingsTitle => 'Ajustes';

  @override
  String get tourSettingsBody =>
      'Tema claro ou escuro, idioma, país, sua conta e este manual, caso queira ver de novo.';

  @override
  String get tourImportant => 'Importante';

  @override
  String get tourLockTitle => 'Bloqueie com o cadeado';

  @override
  String get tourLockBody =>
      'Vai correr, caminhar ou guardar o celular no bolso ouvindo música? Não use o botão de bloqueio do celular: quando a tela apaga, o YouTube pausa a música. Toque no cadeado do Auralis, acima do vídeo: a tela fica bloqueada, nada é tocado sem querer e a música continua tocando. Para desbloquear, mantenha o cadeado pressionado. Com a rádio não precisa: ela toca mesmo com o celular bloqueado.';

  @override
  String get tourLockPhoneLabel => 'Botão de bloqueio do celular';

  @override
  String get tourLockPhoneResult => 'A música pausa';

  @override
  String get tourLockAppLabel => 'Cadeado do Auralis';

  @override
  String get tourLockAppResult => 'A música continua tocando';

  @override
  String get tourFloatingTitle => 'Música por cima de outros apps';

  @override
  String get tourFloatingBody =>
      'Se você sair do Auralis enquanto uma música toca, o vídeo continua em uma janela flutuante: converse, veja suas mensagens ou navegue sem parar de ouvir. Nessa janela você troca de música, pausa ou bloqueia com o cadeado.';

  @override
  String get tourDoneTitle => 'Tudo pronto!';

  @override
  String get tourDoneBody =>
      'Com sua conta do Google, suas playlists e rádios favoritas ficam salvas na nuvem: entre em outro celular e elas estarão prontas. E lembre: para ouvir música com o celular no bolso, use o cadeado do Auralis, não o botão de bloqueio. Este passeio está em Ajustes → Manual do usuário.';

  @override
  String get tourDoneBodyNoAccount =>
      'Você já conhece o principal. Lembre: para ouvir música com o celular no bolso, use o cadeado do Auralis, não o botão de bloqueio. Este passeio está em Ajustes → Manual do usuário.';

  @override
  String welcomeTitle(String appName) {
    return 'Boas-vindas ao $appName';
  }

  @override
  String get welcomeSubtitle =>
      'Rádios ao vivo e sua música do YouTube, em um só lugar.';

  @override
  String get welcomeRadiosTitle => 'Rádios ao vivo';

  @override
  String get welcomeRadiosBody =>
      'Do Peru e do mundo, tocando mesmo com a tela apagada.';

  @override
  String get welcomeMusicTitle => 'Sua música';

  @override
  String get welcomeMusicBody =>
      'Mixes com músicas oficiais e playlists próprias com o que você buscar no YouTube. Com o cadeado, sua música continua tocando com o celular no bolso.';

  @override
  String get welcomeCloudTitle => 'Em todos os seus celulares';

  @override
  String get welcomeCloudBody =>
      'Entre com o Google: suas playlists e favoritas ficam salvas na sua conta e te esperam em qualquer celular.';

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
      'No Início, com \"Rádios\" escolhido, toque em qualquer rádio para ouvir. Ela continua tocando se você sair do app ou apagar a tela, e você pausa ou para pela notificação. Puxe a lista para baixo para atualizá-la.';

  @override
  String get manualCountryTitle => 'Países, gêneros e regiões';

  @override
  String get manualCountryBody =>
      'Em Início, o botão com a bandeira permite explorar as rádios de outros países. O app sempre abre com o seu país, que você escolhe em Ajustes. Com “Rádio surpresa” toca uma ao acaso de qualquer parte do mundo. Em Buscar, gêneros e regiões filtram as rádios; toque de novo para tirar.';

  @override
  String get manualMusicTitle => 'Música do YouTube';

  @override
  String get manualMusicBody =>
      'Escolha \"Música\" no topo. Toque em um mix para ouvir músicas oficiais sem parar, ou busque a que quiser. Como o YouTube exige, o vídeo sempre aparece e pausa se você sair do app; ao sair ele pode continuar numa janelinha flutuante.';

  @override
  String get manualSearchTitle => 'Busca e busca por voz';

  @override
  String get manualSearchBody =>
      'Em Buscar digite o nome de uma rádio ou música, ou toque no microfone e fale em voz alta. Antes de buscar você vê o que é recente: em Rádios, os gêneros, as regiões e as rádios que ouviu há pouco; em Música, os mixes e suas buscas recentes.';

  @override
  String get manualFavoritesTitle => 'Meus favoritos';

  @override
  String get manualFavoritesBody =>
      'Toque no coração de uma rádio para salvá-la. Você as encontra na aba Favoritos quando está em Rádios.';

  @override
  String get manualPlaylistsTitle => 'Playlists e Meu Mix';

  @override
  String get manualPlaylistsBody =>
      'Com \"+ Playlist\" você salva uma música nas suas playlists, até a que toca na rádio. Em Meu Mix você toca, em ordem ou aleatório, e pode reordenar, renomear ou excluir.';

  @override
  String get manualPlayerTitle => 'Player e temporizador';

  @override
  String get manualPlayerBody =>
      'Toque no player embaixo para abri-lo. Dali você compartilha a rádio, marca como favorita ou põe o temporizador para desligar sozinha.';

  @override
  String get manualLockTitle => 'Cadeado: música no bolso';

  @override
  String get manualLockBody =>
      'Para ouvir música enquanto corre, caminha ou leva o celular no bolso, use o cadeado do Auralis e não o botão de bloqueio do celular: com a tela apagada, o YouTube pausa a música. O cadeado fica acima do vídeo, no player e na janela flutuante. Ele bloqueia a tela para nada ser tocado sem querer e a música continua tocando; a tela fica acesa com o brilho do seu celular. Para desbloquear, mantenha o cadeado pressionado.';

  @override
  String get manualAccountTitle => 'Sua conta';

  @override
  String get manualAccountBody =>
      'Entre com o Google ou crie uma conta com seu e-mail para salvar suas playlists e rádios favoritas. Em outro telefone, entre com a mesma conta e elas estarão prontas. Em Minha conta você troca a foto, o nome e a idade, sai ou exclui a conta.';

  @override
  String get manualSettingsTitle => 'Ajustes';

  @override
  String get manualSettingsBody =>
      'Tema claro ou escuro, idioma, país das rádios, compartilhar o app, política de privacidade e Sobre, com o contato de suporte.';

  @override
  String get youtubeTooManySearches =>
      'Você já fez muitas buscas novas hoje. As buscas anteriores, suas playlists e os mixes continuam funcionando; amanhã você pode buscar mais.';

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
      'Abra o link que enviamos. Até lá, suas playlists e favoritas ficam só neste telefone.';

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
      'E-mail confirmado. Suas playlists e favoritas já são salvas na sua conta.';

  @override
  String get syncFull =>
      'Sua biblioteca é grande demais para a conta. Remova algumas músicas ou playlists para sincronizar de novo.';

  @override
  String get deleteAccountPassword => 'Escreva sua senha para confirmar';
}
