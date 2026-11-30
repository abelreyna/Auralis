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
}
