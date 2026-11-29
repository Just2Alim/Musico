import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../themes/app_theme.dart';
import 'apple_music_controller.dart';
import 'apple_music_gateway.dart';

class AppleMusicScreen extends StatelessWidget {
  const AppleMusicScreen({super.key, required this.controller});

  final AppleMusicController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Apple Music'),
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          const _AmbientBackdrop(),
          SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
                  child: controller.isAuthorized
                      ? _connectedContent(context)
                      : _connectContent(context),
                ),
              ),
            ),
          ),
          if (controller.currentTrack != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: _AppleMusicPlayerBar(controller: controller),
            ),
        ],
      ),
    ),
  );

  Widget _connectContent(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Center(
      child: SingleChildScrollView(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: reduceMotion ? 1 : 0.96, end: 1),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 620),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppTheme.surface.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.accent.withValues(alpha: 0.08),
                  blurRadius: 44,
                  spreadRadius: 3,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B7D), Color(0xFF9B46F5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: const Icon(
                    Icons.music_note_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  'Вся твоя музыка — в Musico',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 30,
                    height: 1.12,
                    letterSpacing: -0.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Подключи аккаунт Apple Music, чтобы искать песни и слушать каталог прямо здесь.',
                  style: TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 15,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 24),
                const _FeatureLine(
                  icon: Icons.library_music_rounded,
                  label: 'Поиск по каталогу песен Apple Music',
                ),
                const SizedBox(height: 12),
                const _FeatureLine(
                  icon: Icons.graphic_eq_rounded,
                  label: 'Полное воспроизведение по подписке',
                ),
                const SizedBox(height: 12),
                const _FeatureLine(
                  icon: Icons.lock_outline_rounded,
                  label: 'Вход и разрешение обрабатывает Apple',
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.isConnecting
                        ? null
                        : controller.connect,
                    icon: controller.isConnecting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF062016),
                            ),
                          )
                        : const Icon(Icons.apple_rounded),
                    label: Text(
                      controller.isConnecting
                          ? 'Подключаем…'
                          : 'Подключить Apple Music',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      foregroundColor: const Color(0xFF062016),
                      minimumSize: const Size.fromHeight(56),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (controller.errorMessage.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(message: controller.errorMessage),
                ],
                const SizedBox(height: 20),
                Center(
                  child: TextButton.icon(
                    onPressed: () => context.go('/home'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: const Text('Продолжить с каталогом Musico'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _connectedContent(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Найди следующую любимую песню',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 6),
                Text(
                  'Ищем прямо в каталоге Apple Music',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.check_circle_rounded, color: AppTheme.accent),
        ],
      ),
      const SizedBox(height: 22),
      TextField(
        key: const Key('apple-music-search'),
        textInputAction: TextInputAction.search,
        onSubmitted: controller.search,
        decoration: InputDecoration(
          hintText: 'Песня, альбом или исполнитель',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: IconButton(
            tooltip: 'Искать в Apple Music',
            onPressed: controller.isSearching
                ? null
                : () => controller.search(controller.query),
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
        ),
      ),
      if (controller.errorMessage.isNotEmpty) ...[
        const SizedBox(height: 14),
        _ErrorBanner(message: controller.errorMessage),
      ],
      const SizedBox(height: 20),
      Expanded(
        child: controller.isSearching
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.accent),
              )
            : controller.results.isEmpty
            ? _EmptySearchState(hasQuery: controller.query.isNotEmpty)
            : ListView.separated(
                itemCount: controller.results.length,
                separatorBuilder: (_, _) => const SizedBox(height: 9),
                itemBuilder: (context, index) => _AppleMusicResultTile(
                  track: controller.results[index],
                  onPlay: () => controller.play(controller.results[index]),
                ),
              ),
      ),
    ],
  );
}

class _AmbientBackdrop extends StatelessWidget {
  const _AmbientBackdrop();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: Alignment.topRight,
      child: Container(
        width: 420,
        height: 420,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              const Color(0xFF8B42ED).withValues(alpha: 0.13),
              Colors.transparent,
            ],
          ),
        ),
      ),
    ),
  );
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppTheme.accent, size: 20),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: .88),
            fontSize: 14,
          ),
        ),
      ),
    ],
  );
}

class _AppleMusicResultTile extends StatelessWidget {
  const _AppleMusicResultTile({required this.track, required this.onPlay});

  final AppleMusicTrack track;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onPlay,
      borderRadius: BorderRadius.circular(18),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.outlineVariant.withValues(alpha: .36),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Row(
            children: [
              Hero(
                tag: 'apple-music-art-${track.id}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    track.artworkUrl,
                    width: 58,
                    height: 58,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const _ArtworkFallback(size: 58),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${track.artist} · ${track.album}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Воспроизвести ${track.title}',
                onPressed: onPlay,
                icon: const Icon(Icons.play_circle_fill_rounded),
                color: AppTheme.accent,
                iconSize: 34,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _EmptySearchState extends StatelessWidget {
  const _EmptySearchState({required this.hasQuery});

  final bool hasQuery;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          hasQuery ? Icons.search_off_rounded : Icons.auto_awesome_rounded,
          size: 40,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text(
          hasQuery ? 'Ничего не найдено' : 'Попробуй найти трек или артиста',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

class _AppleMusicPlayerBar extends StatelessWidget {
  const _AppleMusicPlayerBar({required this.controller});

  final AppleMusicController controller;

  @override
  Widget build(BuildContext context) {
    final track = controller.currentTrack!;
    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      child: Material(
        color: const Color(0xFF1D2521),
        borderRadius: BorderRadius.circular(21),
        elevation: 12,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              Hero(
                tag: 'apple-music-art-${track.id}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    track.artworkUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const _ArtworkFallback(size: 48),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Предыдущий трек',
                onPressed: controller.skipToPrevious,
                icon: const Icon(Icons.skip_previous_rounded),
              ),
              IconButton.filled(
                tooltip: controller.isPlaying ? 'Пауза' : 'Продолжить',
                onPressed: controller.togglePlayback,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  foregroundColor: const Color(0xFF062016),
                ),
                icon: Icon(
                  controller.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Следующий трек',
                onPressed: controller.skipToNext,
                icon: const Icon(Icons.skip_next_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArtworkFallback extends StatelessWidget {
  const _ArtworkFallback({this.size = 58});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: const ColoredBox(
      color: AppTheme.elevatedSurface,
      child: Icon(Icons.music_note_rounded, color: AppTheme.accent),
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFFF6B70).withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFFF6B70).withValues(alpha: 0.3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          color: Color(0xFFFF9A9E),
          size: 19,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: Color(0xFFFF9A9E), fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
