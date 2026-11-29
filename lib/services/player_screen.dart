import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import 'package:flutter/services.dart';
import '../providers/audio_player_provider.dart';
import '../features/player/playback_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/music_repository.dart';
import '../widgets/music_credit.dart';
import '../widgets/playback_progress.dart';
import '../widgets/track_artwork.dart';

class PlayerScreen extends StatefulWidget {
  final Map<String, dynamic> arguments;

  const PlayerScreen({Key? key, required this.arguments}) : super(key: key);

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with WidgetsBindingObserver {
  List<dynamic> _userPlaylists = [];
  bool _isLoadingPlaylists = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTrack();
    _checkUserId();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // Приложение в фоновом режиме
    }
  }

  Future<void> _checkUserId() async {
    // Supabase manages the persisted authentication session.
  }

  void _loadTrack() {
    final int trackId = widget.arguments['trackId'];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final playback = context.read<PlaybackCubit>();
      // A selected search result may already be playing from an external
      // catalog. Re-fetching it by ID would incorrectly query Supabase.
      if (playback.state.currentTrack?.id != trackId) {
        playback.loadTrackById(trackId);
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  Future<void> _toggleFavorite(
    Track track,
    AudioPlayerAlternativeProvider provider,
  ) async {
    await provider.toggleFavorite();
    if (!mounted || provider.errorMessage.isEmpty) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(provider.errorMessage)));
  }

  Future<void> _loadUserPlaylists() async {
    setState(() {
      _isLoadingPlaylists = true;
    });

    try {
      if (Supabase.instance.client.auth.currentUser == null) {
        if (mounted) setState(() => _userPlaylists = []);
        return;
      }
      // Read playlists for the active Supabase user.
      final playlists = await context.read<MusicRepository>().playlists(
        ownerId: Supabase.instance.client.auth.currentUser?.id,
      );
      if (!mounted) return;
      setState(() => _userPlaylists = playlists);
    } catch (e) {
      if (!mounted) return;
      debugPrint('Exception in _loadUserPlaylists: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить плейлисты: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingPlaylists = false);
      }
    }
  }

  Future<void> _addToPlaylist(int trackId, int playlistId) async {
    try {
      debugPrint('Adding track $trackId to playlist $playlistId');

      await context.read<MusicRepository>().addTrack(playlistId, trackId);
      if (!mounted) return;
      {
        debugPrint('Track successfully added to playlist');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Трек добавлен в плейлист')),
        );
        Navigator.pop(context); // Закрываем bottom sheet
      }
    } catch (e) {
      if (!mounted) return;
      debugPrint('Exception when adding track to playlist: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Произошла ошибка: $e')));
    }
  }

  void _showOptionsBottomSheet(BuildContext context, Track track) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return StatefulBuilder(
          builder: (context, setState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Опции трека',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Divider(color: colors.outlineVariant),
                  if (MusicCredit.supports(track))
                    ListTile(
                      leading: const Icon(Icons.copyright),
                      title: const Text('Авторство и лицензия'),
                      subtitle: Text(
                        'Kevin MacLeod · CC BY 4.0',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Авторство и лицензия'),
                          content: SingleChildScrollView(
                            child: MusicCredit(track: track),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text('Закрыть'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ListTile(
                    leading: const Icon(Icons.queue_music),
                    title: const Text('В очередь воспроизведения'),
                    onTap: () {
                      // Добавляем трек в очередь воспроизведения
                      Provider.of<AudioPlayerAlternativeProvider>(
                        context,
                        listen: false,
                      ).addToQueue(track);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Трек добавлен в очередь воспроизведения',
                          ),
                        ),
                      );
                    },
                  ),
                  if (track.source == 'supabase')
                    Consumer<AudioPlayerAlternativeProvider>(
                      builder: (context, provider, child) {
                        return ListTile(
                          leading: Icon(
                            track.isLiked
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: track.isLiked
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                          title: Text(
                            track.isLiked
                                ? 'Удалить из избранного'
                                : 'Добавить в избранное',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          onTap: () async {
                            await _toggleFavorite(track, provider);
                            if (context.mounted) Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.link_rounded),
                    title: const Text('Скопировать название трека'),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.pop(context);
                      await Clipboard.setData(
                        ClipboardData(
                          text: '${track.name} — ${track.artist} · Musico',
                        ),
                      );
                      if (!mounted) return;
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Название трека скопировано'),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('Информация о треке'),
                    onTap: () {
                      // Логика для функции "Информация о треке"
                      Navigator.pop(context);
                      _showTrackInfoDialog(context, track);
                    },
                  ),
                  if (track.source == 'supabase')
                    ListTile(
                      leading: const Icon(Icons.playlist_add),
                      title: const Text('Добавить в плейлист'),
                      onTap: () {
                        // Закрываем текущий bottom sheet
                        Navigator.pop(context);

                        // Открываем новый bottom sheet для выбора плейлиста
                        _showAddToPlaylistBottomSheet(context, track);
                      },
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSleepTimerOptions(
    BuildContext context, {
    required Duration position,
    required Duration duration,
  }) {
    final player = context.read<AudioPlayerAlternativeProvider>();
    final timerRemaining = player.sleepTimerRemaining;
    final trackRemaining = duration - position;
    final safeTrackRemaining = trackRemaining.isNegative
        ? Duration.zero
        : trackRemaining;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Таймер сна',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text('Остановить музыку автоматически'),
            ),
            for (final option in <(String, Duration)>[
              ('Через 15 минут', const Duration(minutes: 15)),
              ('Через 30 минут', const Duration(minutes: 30)),
              ('Через 45 минут', const Duration(minutes: 45)),
              ('Через 1 час', const Duration(hours: 1)),
            ])
              ListTile(
                leading: const Icon(Icons.bedtime_outlined),
                title: Text(option.$1),
                onTap: () {
                  player.startSleepTimer(option.$2);
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Таймер: ${option.$1.toLowerCase()}'),
                    ),
                  );
                },
              ),
            if (safeTrackRemaining > Duration.zero)
              ListTile(
                leading: const Icon(Icons.music_note_rounded),
                title: const Text('В конце текущего трека'),
                onTap: () {
                  player.startSleepTimer(safeTrackRemaining);
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Музыка остановится в конце трека.'),
                    ),
                  );
                },
              ),
            if (player.sleepTimerActive)
              ListTile(
                leading: const Icon(Icons.timer_off_outlined),
                title: const Text('Отключить таймер'),
                subtitle: timerRemaining == null
                    ? null
                    : Text(
                        'Осталось около ${timerRemaining.inMinutes + 1} мин.',
                      ),
                onTap: () {
                  player.cancelSleepTimer();
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddToPlaylistBottomSheet(
    BuildContext unused,
    Track track,
  ) async {
    if (Supabase.instance.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Войдите, чтобы добавлять треки в плейлисты.'),
        ),
      );
      return;
    }
    await _loadUserPlaylists();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return StatefulBuilder(
          builder: (context, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Добавить в плейлист',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Divider(color: colors.outlineVariant),

                // Опция создания нового плейлиста
                ListTile(
                  leading: Icon(
                    Icons.add_circle_outline,
                    color: colors.primary,
                  ),
                  title: const Text('Создать новый плейлист'),
                  onTap: () {
                    Navigator.pop(context);
                    _showCreatePlaylistDialog(context, track);
                  },
                ),

                Divider(color: colors.outlineVariant),

                // Список существующих плейлистов
                Expanded(
                  child: _isLoadingPlaylists
                      ? Center(
                          child: CircularProgressIndicator(
                            color: colors.primary,
                          ),
                        )
                      : _userPlaylists.isEmpty
                      ? Center(
                          child: Text(
                            'У вас пока нет плейлистов',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _userPlaylists.length,
                          itemBuilder: (context, index) {
                            final playlist = _userPlaylists[index];
                            return ListTile(
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  image: playlist['imageUrl'] != null
                                      ? DecorationImage(
                                          image: NetworkImage(
                                            playlist['imageUrl'],
                                          ),
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                  color: colors.surfaceContainerHighest,
                                ),
                                child: playlist['imageUrl'] == null
                                    ? Icon(
                                        Icons.music_note,
                                        color: colors.onSurfaceVariant,
                                        size: 24,
                                      )
                                    : null,
                              ),
                              title: Text(
                                playlist['name'] ?? 'Без названия',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              subtitle: Text(
                                '${playlist['track_count'] ?? playlist['trackCount'] ?? 0} треков',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: colors.onSurfaceVariant),
                              ),
                              onTap: () {
                                _addToPlaylist(track.id, playlist['id']);
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCreatePlaylistDialog(BuildContext unused, Track track) {
    final TextEditingController nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: const Text('Создать плейлист'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(hintText: 'Название плейлиста'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameController.text.trim().isNotEmpty) {
                  // Создаем плейлист и добавляем в него трек
                  await _createPlaylistAndAddTrack(
                    nameController.text.trim(),
                    track.id,
                  );
                  if (context.mounted) Navigator.pop(context);
                }
              },
              child: const Text('Создать'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createPlaylistAndAddTrack(String name, int trackId) async {
    try {
      debugPrint('Creating playlist "$name" and adding track $trackId');

      // Создаем плейлист
      final repository = context.read<MusicRepository>();
      final playlistId = await repository.createPlaylist(name);
      await repository.addTrack(playlistId, trackId);
      if (!mounted) return;

      // Обновляем список плейлистов
      _loadUserPlaylists();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Плейлист "$name" создан и трек добавлен')),
      );
    } catch (e) {
      if (!mounted) return;
      debugPrint('Exception when creating playlist and adding track: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Произошла ошибка: $e')));
    }
  }

  void _showTrackInfoDialog(BuildContext unused, Track track) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: const Text('Информация о треке'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoRow('Название', track.name),
              const SizedBox(height: 8),
              _infoRow('Исполнитель', track.artist),
              const SizedBox(height: 8),
              _infoRow(
                'Длительность',
                _formatDuration(Duration(seconds: track.duration)),
              ),
              if (track.genre != null && track.genre!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _infoRow('Жанр', track.genre!),
              ],
              const SizedBox(height: 8),
              _infoRow('ID трека', '${track.id}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Закрыть'),
            ),
          ],
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        Expanded(
          child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlaybackCubit, PlaybackState>(
      builder: (context, playback) {
        final track = playback.currentTrack;
        final isLoading = playback.isLoading;
        final isPlaying = playback.isPlaying;
        final position = playback.position;
        final duration = playback.duration;
        final colors = Theme.of(context).colorScheme;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: track == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (playback.errorMessage.isEmpty)
                        const CircularProgressIndicator()
                      else ...[
                        Text(
                          playback.errorMessage,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () =>
                              context.read<PlaybackCubit>().loadTrackById(
                                widget.arguments['trackId'] as int,
                              ),
                          child: const Text('Повторить'),
                        ),
                      ],
                    ],
                  ),
                )
              : Stack(
                  children: [
                    // Background with blur
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            colors.primary.withValues(alpha: .25),
                            Theme.of(context).scaffoldBackgroundColor,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                        child: Container(
                          color: Theme.of(
                            context,
                          ).scaffoldBackgroundColor.withValues(alpha: 0.72),
                        ),
                      ),
                    ),

                    // Content
                    SafeArea(
                      child: Column(
                        children: [
                          // App bar
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 8.0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    Icons.keyboard_arrow_down,
                                    color: colors.onSurface,
                                    size: 30,
                                  ),
                                  onPressed: () => Navigator.pop(context),
                                ),
                                Text(
                                  'СЕЙЧАС ИГРАЕТ',
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: colors.onSurfaceVariant,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                      ),
                                ),
                                Consumer<AudioPlayerAlternativeProvider>(
                                  builder: (context, sleepTimer, _) =>
                                      IconButton(
                                        key: const Key('sleep-timer-button'),
                                        tooltip: sleepTimer.sleepTimerActive
                                            ? 'Таймер сна включён'
                                            : 'Таймер сна',
                                        icon: Icon(
                                          sleepTimer.sleepTimerActive
                                              ? Icons.timer_rounded
                                              : Icons.bedtime_outlined,
                                          color: sleepTimer.sleepTimerActive
                                              ? colors.primary
                                              : colors.onSurface,
                                        ),
                                        onPressed: () => _showSleepTimerOptions(
                                          context,
                                          position: position,
                                          duration: duration,
                                        ),
                                      ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.more_vert,
                                    color: colors.onSurface,
                                  ),
                                  onPressed: () {
                                    _showOptionsBottomSheet(context, track);
                                  },
                                ),
                              ],
                            ),
                          ),

                          // Album art
                          Expanded(
                            flex: 4,
                            child: Padding(
                              padding: const EdgeInsets.all(30.0),
                              child: AnimatedScale(
                                scale: isPlaying ? 1 : .94,
                                duration: const Duration(milliseconds: 420),
                                curve: Curves.easeOutCubic,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: [
                                      BoxShadow(
                                        color: colors.primary.withValues(
                                          alpha: isPlaying ? .18 : .08,
                                        ),
                                        spreadRadius: 2,
                                        blurRadius: 32,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                    gradient: LinearGradient(
                                      colors: [
                                        colors.primary,
                                        colors.secondary,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: TrackArtwork(
                                    imageUrl: track.coverImageUrl,
                                    title: track.name,
                                    artist: track.artist,
                                    borderRadius: 24,
                                    showLabel: false,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Track info
                          Expanded(
                            flex: 3,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 30.0,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              track.name,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .headlineSmall
                                                  ?.copyWith(
                                                    fontSize: 24,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              track.artist,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.copyWith(
                                                    color:
                                                        colors.onSurfaceVariant,
                                                  ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          track.isLiked
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: track.isLiked
                                              ? colors.primary
                                              : colors.onSurfaceVariant,
                                          size: 30,
                                        ),
                                        onPressed: () => _toggleFavorite(
                                          track,
                                          context
                                              .read<
                                                AudioPlayerAlternativeProvider
                                              >(),
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Progress slider
                                  const SizedBox(height: 30),
                                  PlaybackProgress(
                                    position: position,
                                    duration: duration,
                                    onSeek: context
                                        .read<PlaybackCubit>()
                                        .seekTo,
                                  ),

                                  // Time indicators
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20.0,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _formatDuration(position),
                                          style: TextStyle(
                                            color: colors.onSurfaceVariant,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          _formatDuration(duration),
                                          style: TextStyle(
                                            color: colors.onSurfaceVariant,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Playback controls
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: [
                                        IconButton(
                                          tooltip: 'Перемешивание',
                                          icon: Icon(
                                            Icons.shuffle,
                                            color: playback.shuffleEnabled
                                                ? colors.primary
                                                : colors.onSurfaceVariant,
                                          ),
                                          onPressed: () {
                                            context
                                                .read<PlaybackCubit>()
                                                .toggleShuffle();
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  playback.shuffleEnabled
                                                      ? 'Перемешивание включено'
                                                      : 'Перемешивание выключено',
                                                ),
                                                duration: const Duration(
                                                  seconds: 1,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        IconButton(
                                          tooltip: 'Предыдущий трек',
                                          icon: Icon(
                                            Icons.skip_previous,
                                            color: colors.onSurface,
                                            size: 36,
                                          ),
                                          onPressed: () {
                                            context
                                                .read<PlaybackCubit>()
                                                .playPrevious();
                                          },
                                        ),
                                        _buildPlayButton(
                                          context,
                                          isLoading,
                                          isPlaying,
                                        ),
                                        IconButton(
                                          tooltip: 'Следующий трек',
                                          icon: Icon(
                                            Icons.skip_next,
                                            color: colors.onSurface,
                                            size: 36,
                                          ),
                                          onPressed: () {
                                            context
                                                .read<PlaybackCubit>()
                                                .playNext();
                                          },
                                        ),
                                        IconButton(
                                          tooltip: 'Повтор',
                                          icon: Icon(
                                            Icons.repeat,
                                            color: playback.repeatEnabled
                                                ? colors.primary
                                                : colors.onSurfaceVariant,
                                          ),
                                          onPressed: () {
                                            context
                                                .read<PlaybackCubit>()
                                                .toggleRepeat();
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  playback.repeatEnabled
                                                      ? 'Повтор включен'
                                                      : 'Повтор выключен',
                                                ),
                                                duration: const Duration(
                                                  seconds: 1,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildPlayButton(
    BuildContext context,
    bool isLoading,
    bool isPlaying,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    if (isLoading) {
      return Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primary.withValues(alpha: 0.18),
        ),
        child: Center(
          child: SizedBox.square(
            dimension: 30,
            child: CircularProgressIndicator(
              color: primary,
              strokeWidth: 3,
              semanticsLabel: 'Загрузка трека',
            ),
          ),
        ),
      );
    }

    return Container(
      width: 70,
      height: 70,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: primary,
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.2),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        tooltip: isPlaying ? 'Пауза' : 'Воспроизвести',
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            key: ValueKey(isPlaying),
            color: Theme.of(context).colorScheme.onPrimary,
            size: 40,
          ),
        ),
        onPressed: () => context.read<PlaybackCubit>().togglePlayPause(),
      ),
    );
  }
}
