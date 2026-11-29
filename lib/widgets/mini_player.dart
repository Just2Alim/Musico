import 'package:flutter/material.dart';
import 'track_artwork.dart';

class MiniPlayer extends StatelessWidget {
  final String trackName;
  final String artistName;
  final String? coverImageUrl;
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback onTap;
  final VoidCallback onPlayPause;
  final VoidCallback? onNext;
  final VoidCallback? onLike;
  final bool isLiked;

  const MiniPlayer({
    Key? key,
    required this.trackName,
    required this.artistName,
    this.coverImageUrl,
    required this.isPlaying,
    required this.isLoading,
    required this.onTap,
    required this.onPlayPause,
    this.onNext,
    this.onLike,
    this.isLiked = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outline.withValues(alpha: .55)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              const SizedBox(width: 10),
              SizedBox.square(
                dimension: 50,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: TrackArtwork(
                    imageUrl: coverImageUrl,
                    title: trackName,
                    artist: artistName,
                    borderRadius: 11,
                    showLabel: false,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trackName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      artistName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (onLike != null)
                IconButton(
                  tooltip: isLiked ? 'Убрать из избранного' : 'В избранное',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? colors.primary : colors.onSurfaceVariant,
                    size: 21,
                  ),
                  onPressed: onLike,
                ),
              IconButton(
                tooltip: isLoading
                    ? 'Загрузка трека'
                    : isPlaying
                    ? 'Пауза'
                    : 'Воспроизвести',
                visualDensity: VisualDensity.compact,
                icon: isLoading
                    ? SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          color: colors.primary,
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_filled,
                        color: colors.onSurface,
                        size: 32,
                      ),
                onPressed: isLoading ? null : onPlayPause,
              ),
              if (onNext != null)
                IconButton(
                  tooltip: 'Следующий трек',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.skip_next, color: colors.onSurface),
                  onPressed: onNext,
                ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
