import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../providers/music_provider.dart';
import '../../providers/radio_provider.dart';
import '../shell/app_tour.dart';
import '../shell/shell_controller.dart';
import '../widgets/account_widgets.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../widgets/country_picker.dart';
import '../widgets/genre_card.dart';
import '../widgets/glass.dart';
import '../widgets/live_station_tile.dart';
import '../widgets/mix_card.dart';
import '../widgets/segmented_pill.dart';
import '../widgets/song_tile.dart';
import '../widgets/station_card.dart';
import '../widgets/station_filters.dart';
import 'playlist_screen.dart';

/// Inicio: «Radios en Vivo», recomendados y el catálogo completo, o la música
/// según el selector «Radios | Música».
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.select<ShellController, ContentMode>((s) => s.mode);
    return Column(
      children: [
        const _TopBar(),
        Expanded(
          child: switch (mode) {
            ContentMode.radios => const _RadiosHome(),
            ContentMode.music => const _MusicHome(),
          },
        ),
      ],
    );
  }
}

/// Lupa, selector «Radios | Música» y la foto de la cuenta (o, si la app no
/// tiene cuentas, el botón de tema, que también está en Ajustes).
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellController>();
    final glass = context.glass;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Row(
          children: [
            IconButton(
              key: TourTargets.search,
              tooltip: context.l10n.tabSearch,
              onPressed: () => shell.selectTab(ShellTab.search),
              icon: Icon(
                Icons.search_rounded,
                color: glass.textPrimary,
                size: 28,
              ),
            ),
            Expanded(
              child: Center(
                child: SegmentedPill<ContentMode>(
                  key: TourTargets.mode,
                  options: {
                    ContentMode.radios: context.l10n.modeRadios,
                    ContentMode.music: context.l10n.modeMusic,
                  },
                  selected: shell.mode,
                  onChanged: shell.setMode,
                ),
              ),
            ),
            if (context.select<AccountProvider, bool>((a) => a.isAvailable))
              AccountButton(key: TourTargets.account)
            else
              const ThemeToggleButton(),
          ],
        ),
      ),
    );
  }
}

/// Cambia entre Modo Claro y Modo Oscuro (en Ajustes también está «Según el
/// sistema»).
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<RadioProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: isDark ? context.l10n.lightMode : context.l10n.darkMode,
      onPressed: () =>
          provider.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
      icon: Icon(
        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        color: context.glass.textPrimary,
        size: 26,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Radios
// -----------------------------------------------------------------------------

class _RadiosHome extends StatelessWidget {
  const _RadiosHome();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RadioProvider>();
    final bottom = MediaQuery.paddingOf(context).bottom;
    final l10n = context.l10n;

    if (!provider.hasStations) {
      return Column(
        children: [
          // El país se puede cambiar aunque sus radios no carguen.
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: const CountryButton(),
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : MessageView(
                    icon: Icons.wifi_off_rounded,
                    title: l10n.stationsLoadError,
                    message: l10n.checkConnection,
                    actionLabel: l10n.retry,
                    onAction: provider.loadStations,
                  ),
          ),
        ],
      );
    }

    final results = provider.filteredStations;
    return RefreshIndicator(
      onRefresh: provider.loadStations,
      child: CustomScrollView(
        slivers: [
          if (!provider.hasActiveFilters) ...[
            SliverToBoxAdapter(
              child: SectionHeader(
                l10n.liveRadios,
                trailing: CountryButton(key: TourTargets.country),
              ),
            ),
            SliverToBoxAdapter(
              child: LiveStationsGrid(
                key: TourTargets.liveRadios,
                stations: provider.liveStations,
              ),
            ),
            // Los mixes son de la sección Música; aquí van los géneros de
            // radio, que filtran la lista de abajo.
            if (provider.genres.isNotEmpty) ...[
              SliverToBoxAdapter(child: SectionHeader(l10n.radioGenres)),
              SliverToBoxAdapter(
                child: GenreCarousel(
                  key: TourTargets.genres,
                  genres: provider.genres,
                ),
              ),
            ],
          ],
          if (!provider.radioBrowserAvailable)
            const SliverToBoxAdapter(child: _OfflineNotice()),
          SliverToBoxAdapter(
            child: SectionHeader(
              provider.hasActiveFilters
                  ? l10n.stationCount(results.length)
                  : l10n.allStations,
              trailing: provider.hasActiveFilters
                  ? TextButton(
                      onPressed: provider.clearFilters,
                      child: Text(l10n.clear),
                    )
                  : null,
            ),
          ),
          const SliverToBoxAdapter(child: StationFilters()),
          if (results.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: MessageView(
                icon: Icons.search_off_rounded,
                title: l10n.noResults,
                message: l10n.noStationsMatch,
                actionLabel: l10n.clearFilters,
                onAction: provider.clearFilters,
              ),
            )
          else
            SliverList.builder(
              itemCount: results.length,
              itemBuilder: (context, index) =>
                  StationCard(station: results[index]),
            ),
          SliverPadding(padding: EdgeInsets.only(bottom: bottom + 16)),
        ],
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GlassPanel(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: glass.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.l10n.offlineNotice,
                style: TextStyle(color: glass.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Música
// -----------------------------------------------------------------------------

class _MusicHome extends StatelessWidget {
  const _MusicHome();

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final shell = context.read<ShellController>();
    final glass = context.glass;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final recent = music.recentSongs.take(8).toList();
    final l10n = context.l10n;

    return ListView(
      padding: EdgeInsets.only(bottom: bottom + 16),
      children: [
        SectionHeader(l10n.recommended),
        if (music.mixes.isEmpty && music.mixesLoading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          MixCarousel(mixes: music.mixes),
        SectionHeader(
          l10n.yourPlaylists,
          onSeeAll: music.playlists.isEmpty
              ? null
              : () => shell.selectTab(ShellTab.library),
        ),
        if (music.playlists.isEmpty)
          const _CreatePlaylistCard()
        else
          SizedBox(
            height: 176,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: music.playlists.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final playlist = music.playlists[index];
                return SizedBox(
                  width: 128,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        shell.push(PlaylistScreen(playlistId: playlist.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PlaylistCover(playlist: playlist, size: 128),
                        const SizedBox(height: 6),
                        Text(
                          playlist.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: glass.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          l10n.songCount(playlist.songs.length),
                          style: TextStyle(
                            color: glass.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        if (recent.isNotEmpty) ...[
          SectionHeader(l10n.recentlyPlayed),
          for (var i = 0; i < recent.length; i++)
            SongTile(
              song: recent[i],
              onTap: () =>
                  music.playSongs(recent, start: i, title: l10n.recentlyPlayed),
            ),
        ],
        if (music.canSearch && music.recentSearches.isNotEmpty) ...[
          SectionHeader(l10n.recentSearches),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final query in music.recentSearches)
                  ActionChip(
                    avatar: const Icon(Icons.history_rounded, size: 18),
                    label: Text(query),
                    onPressed: () {
                      shell.selectTab(ShellTab.search);
                      music.search(query);
                    },
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CreatePlaylistCard extends StatelessWidget {
  const _CreatePlaylistCard();

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassPanel(
        glow: AppColors.playlistGradient.first,
        glowStrength: 0.4,
        padding: const EdgeInsets.all(16),
        onTap: () async {
          final music = context.read<MusicProvider>();
          final name = await showPlaylistNameDialog(context);
          if (name != null) await music.createPlaylist(name);
        },
        child: Row(
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: AppColors.playlistGradient),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(10),
                child: Icon(Icons.add_rounded, color: Colors.white),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.createFirstPlaylist,
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    context.l10n.createFirstPlaylistHint,
                    style: TextStyle(
                      color: glass.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
