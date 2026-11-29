import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../features/player/playback_cubit.dart';

import '../providers/music_data_provider.dart';
import '../widgets/track_artwork.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Future<void>? _refreshing;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 3,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
      vsync: this,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  Future<void> _refresh() => _refreshing ??= _loadLibrary().whenComplete(() {
    _refreshing = null;
  });

  Future<void> _loadLibrary() async {
    final music = context.read<MusicDataProvider>();
    await Future.wait([
      music.loadUserPlaylists(),
      music.loadFavoriteTracks(),
      music.loadRecentlyPlayed(),
    ]);
  }

  Future<void> _createPlaylist() async {
    final music = context.read<MusicDataProvider>();
    if (!music.isSignedIn) {
      await context.push('/login');
      if (mounted) await _refresh();
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreatePlaylistDialog(),
    );
    if (!mounted || name == null) return;
    final created = await music.createPlaylist(name);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(created ? 'Плейлист создан' : music.errorMessage)),
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Моя музыка'),
      actions: [
        IconButton(
          tooltip: 'Новый плейлист',
          onPressed: context.watch<MusicDataProvider>().isLoading
              ? null
              : _createPlaylist,
          icon: const Icon(Icons.add),
        ),
      ],
      bottom: TabBar(
        controller: _tabs,
        tabs: const [
          Tab(text: 'Плейлисты'),
          Tab(text: 'Избранное'),
          Tab(text: 'История'),
        ],
      ),
    ),
    body: Consumer<MusicDataProvider>(
      builder: (context, music, _) => TabBarView(
        controller: _tabs,
        children: [
          _PlaylistsList(
            playlists: music.userPlaylists,
            onCreate: _createPlaylist,
            onRefresh: _refresh,
          ),
          _TracksList(tracks: music.favoriteTracks, onRefresh: _refresh),
          _TracksList(tracks: music.recentlyPlayed, onRefresh: _refresh),
        ],
      ),
    ),
  );
}

class _PlaylistsList extends StatelessWidget {
  const _PlaylistsList({
    required this.playlists,
    required this.onCreate,
    required this.onRefresh,
  });
  final List<Playlist> playlists;
  final VoidCallback onCreate;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (playlists.isEmpty) {
      return _RefreshableEmpty(
        onRefresh: onRefresh,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.queue_music_rounded,
                size: 34,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Создайте первый плейлист',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Соберите любимые треки в одну подборку',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Создать плейлист'),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        itemCount: playlists.length,
        itemBuilder: (context, index) {
          final playlist = playlists[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  await context.push('/playlist/${playlist.id}');
                  if (context.mounted) await onRefresh();
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              colors.primary.withValues(alpha: .8),
                              colors.secondary.withValues(alpha: .7),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.queue_music_rounded,
                          color: colors.onPrimary,
                          size: 27,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              playlist.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${playlist.trackCount} треков',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TracksList extends StatelessWidget {
  const _TracksList({required this.tracks, required this.onRefresh});
  final List<dynamic> tracks;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (tracks.isEmpty) {
      return _RefreshableEmpty(
        onRefresh: onRefresh,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.music_note_rounded,
              size: 46,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Пока здесь пусто',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Добавленные треки появятся на этой вкладке',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        itemCount: tracks.length,
        itemBuilder: (context, index) {
          final track = Map<String, dynamic>.from(tracks[index] as Map);
          final id = track['id'] as int? ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: SizedBox.square(
                  dimension: 48,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: TrackArtwork(
                      imageUrl:
                          track['cover_image_url'] as String? ??
                          track['cover_url'] as String?,
                      title: track['name'] as String? ?? 'Трек',
                      artist: track['artist'] as String? ?? 'Исполнитель',
                      borderRadius: 10,
                      showLabel: false,
                    ),
                  ),
                ),
                title: Text(
                  track['name'] as String? ?? 'Трек',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  track['artist'] as String? ?? 'Исполнитель',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Icon(
                  Icons.play_circle_outline_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                onTap: () async {
                  await context.read<PlaybackCubit>().playTracks(
                    List<Map<String, dynamic>>.from(tracks),
                    id,
                  );
                  if (context.mounted) {
                    await context.push('/player/$id');
                    if (context.mounted) await onRefresh();
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RefreshableEmpty extends StatelessWidget {
  const _RefreshableEmpty({required this.onRefresh, required this.child});
  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(hasScrollBody: false, child: Center(child: child)),
      ],
    ),
  );
}

class _CreatePlaylistDialog extends StatefulWidget {
  const _CreatePlaylistDialog();

  @override
  State<_CreatePlaylistDialog> createState() => _CreatePlaylistDialogState();
}

class _CreatePlaylistDialogState extends State<_CreatePlaylistDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Новый плейлист'),
    content: Form(
      key: _formKey,
      child: TextFormField(
        controller: _name,
        autofocus: true,
        maxLength: 100,
        decoration: const InputDecoration(labelText: 'Название'),
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submit(),
        validator: (value) =>
            value == null || value.trim().isEmpty ? 'Введите название' : null,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Отмена'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Создать')),
    ],
  );
}
