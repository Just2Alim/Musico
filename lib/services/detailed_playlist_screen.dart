import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/player/playback_cubit.dart';
import '../providers/music_data_provider.dart';
import '../widgets/track_artwork.dart';

class DetailedPlaylistScreen extends StatefulWidget {
  const DetailedPlaylistScreen({super.key, required this.arguments});
  final Map<String, dynamic> arguments;

  @override
  State<DetailedPlaylistScreen> createState() => _DetailedPlaylistScreenState();
}

class _DetailedPlaylistScreenState extends State<DetailedPlaylistScreen> {
  bool _loading = true;
  bool _failed = false;
  Map<String, dynamic>? _playlist;
  List<dynamic> _tracks = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await context.read<MusicDataProvider>().getPlaylistDetails(
        widget.arguments['playlistId'] as int,
      );
      if (!mounted) return;
      setState(() {
        _playlist = data;
        _tracks = data?['tracks'] as List<dynamic>? ?? [];
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = _playlist?['name'] as String? ?? 'Плейлист';
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _playlist == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _failed
                        ? Icons.cloud_off_rounded
                        : Icons.queue_music_rounded,
                    size: 44,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _failed
                        ? 'Не удалось загрузить плейлист'
                        : 'Плейлист не найден',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (_failed) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Повторить'),
                    ),
                  ],
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                  child: Row(
                    children: [
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            colors: [
                              colors.primary.withValues(alpha: .8),
                              colors.secondary.withValues(alpha: .55),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _tracks.isNotEmpty
                            ? TrackArtwork(
                                imageUrl:
                                    (_tracks.first as Map)['cover_image_url']
                                        as String? ??
                                    (_tracks.first as Map)['cover_url']
                                        as String?,
                                title: name,
                                artist: 'Musico',
                                borderRadius: 18,
                                showLabel: false,
                              )
                            : Icon(
                                Icons.queue_music_rounded,
                                size: 46,
                                color: colors.onPrimary,
                              ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ВАША ПОДБОРКА',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: colors.primary,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_tracks.length} треков · ${_playlist!['subtitle'] ?? 'Ваша музыкальная подборка'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Row(
                    children: [
                      FilledButton.icon(
                        onPressed: _tracks.isEmpty
                            ? null
                            : () async {
                                final id =
                                    widget.arguments['playlistId'] as int;
                                final playback = context.read<PlaybackCubit>();
                                await playback.playPlaylist(id);
                                final playingId =
                                    playback.state.currentTrack?.id ??
                                    (_tracks.first as Map)['id'];
                                if (context.mounted) {
                                  context.push('/player/$playingId');
                                }
                              },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Слушать'),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filledTonal(
                        tooltip: 'Перемешать',
                        onPressed: _tracks.isEmpty
                            ? null
                            : () async {
                                final playback = context.read<PlaybackCubit>();
                                if (!playback.state.shuffleEnabled) {
                                  playback.toggleShuffle();
                                }
                                final id =
                                    widget.arguments['playlistId'] as int;
                                await playback.playPlaylist(id);
                                final playingId =
                                    playback.state.currentTrack?.id ??
                                    (_tracks.first as Map)['id'];
                                if (context.mounted) {
                                  context.push('/player/$playingId');
                                }
                              },
                        icon: const Icon(Icons.shuffle_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: _tracks.isEmpty
                      ? Center(
                          child: Text(
                            'Добавьте треки в плейлист',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                          itemCount: _tracks.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 5),
                          itemBuilder: (context, index) {
                            final track = Map<String, dynamic>.from(
                              _tracks[index] as Map,
                            );
                            final id = track['id'] as int;
                            return Card(
                              child: ListTile(
                                leading: SizedBox(
                                  width: 34,
                                  child: Center(
                                    child: Text(
                                      '${index + 1}'.padLeft(2, '0'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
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
                                trailing: Text(
                                  _duration(track['duration'] as int? ?? 0),
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                ),
                                onTap: () async {
                                  await context
                                      .read<PlaybackCubit>()
                                      .playPlaylist(
                                        widget.arguments['playlistId'] as int,
                                        startTrackId: id,
                                      );
                                  if (context.mounted) {
                                    context.push('/player/$id');
                                  }
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  String _duration(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
