import 'package:flutter/material.dart';
import '../themes/app_theme.dart';
import 'track_artwork.dart';

class AlbumCard extends StatelessWidget {
  final int id;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final VoidCallback onTap;

  const AlbumCard({
    Key? key,
    required this.id,
    required this.title,
    this.subtitle,
    this.imageUrl,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).colorScheme.onSurface;
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    return SizedBox(
      width: 160,
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cover = AspectRatio(
                    aspectRatio: 1,
                    child: _buildCover(),
                  );
                  final labels = <Widget>[
                    const SizedBox(height: 10),
                    Text(
                      title,
                      style: TextStyle(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: TextStyle(color: secondary, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ];
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (constraints.hasBoundedHeight)
                        Flexible(child: cover)
                      else
                        cover,
                      ...labels,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCover() => Container(
    width: 160,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      color: AppTheme.elevatedSurface,
      boxShadow: [
        BoxShadow(
          color: AppTheme.canvas.withValues(alpha: 0.3),
          offset: const Offset(0, 3),
          blurRadius: 8,
        ),
      ],
    ),
    child: TrackArtwork(
      imageUrl: imageUrl,
      title: title,
      artist: subtitle ?? 'Musico',
      borderRadius: 16,
      showLabel: false,
    ),
  );
}
