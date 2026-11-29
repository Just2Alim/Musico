import 'package:flutter/material.dart';
import '../themes/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../features/player/playback_cubit.dart';
import '../providers/music_data_provider.dart';
import '../widgets/mini_player.dart';
import '../widgets/category_header.dart';
import '../widgets/track_list_item.dart';
import '../domain/recommendations/music_recommender.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  static const _recommender = MusicRecommender();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MusicDataProvider>().loadAllData();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 500) {
      context.read<MusicDataProvider>().loadMoreTracks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playback = context.watch<PlaybackCubit>().state;
    final musicProvider = Provider.of<MusicDataProvider>(context);
    final currentTrack = playback.currentTrack;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;
    final contentInset = screenSize.width > 1320
        ? (screenSize.width - 1320) / 2
        : 20.0;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // A quiet tint gives the home screen depth without lowering text contrast.
          Container(
            width: screenSize.width,
            height: screenSize.height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.accent.withValues(alpha: isDark ? 0.13 : 0.10),
                  theme.scaffoldBackgroundColor.withValues(alpha: 0.94),
                  theme.scaffoldBackgroundColor,
                ],
                stops: const [0.0, 0.22, 0.58],
              ),
            ),
          ),

          // Content
          SafeArea(
            child: RefreshIndicator(
              onRefresh: musicProvider.loadAllData,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: _buildAtlasHeader(context)),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: contentInset),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const SizedBox(height: 14),
                        _buildAppleMusicCard(context),
                        if (musicProvider.errorMessage.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              musicProvider.errorMessage,
                              style: const TextStyle(
                                color: Colors.orangeAccent,
                              ),
                            ),
                          ),

                        // Recently Played Tracks
                        const SizedBox(height: 32),
                        CategoryHeader(
                          title: '01   /   СНОВА В ЗВУКЕ',
                          onSeeAllPressed: () =>
                              context.go('/library?tab=history'),
                        ),
                        const SizedBox(height: 16),
                        _buildRecentlyPlayed(context),

                        // Made For You
                        const SizedBox(height: 32),
                        CategoryHeader(
                          title: '02   /   ТВОЯ ЧАСТОТА',
                          onSeeAllPressed: () => context.go('/search'),
                        ),
                        const SizedBox(height: 16),
                        _buildRecommendations(context),

                        const SizedBox(height: 32),
                        const CategoryHeader(
                          title: '03   /   МУЗЫКАЛЬНЫЙ АРХИВ',
                        ),
                        const SizedBox(height: 16),
                        _buildTrackCatalog(context),

                        // Popular Artists
                        const SizedBox(height: 32),
                        CategoryHeader(
                          title: '04   /   ИМЕНА НА РАДАРЕ',
                          onSeeAllPressed: () => context.go('/search'),
                        ),
                        const SizedBox(height: 16),
                        _buildPopularArtists(context),

                        // Spacing for mini player and bottom navigation
                        SizedBox(height: currentTrack != null ? 140 : 80),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Mini Player
          if (currentTrack != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 60, // Space for bottom navigation
              child: MiniPlayer(
                trackName: currentTrack.name,
                artistName: currentTrack.artist,
                coverImageUrl: currentTrack.coverImageUrl,
                isPlaying: playback.isPlaying,
                isLoading: playback.isLoading,
                onTap: () {
                  context.push('/player/${currentTrack.id}');
                },
                onPlayPause: () {
                  context.read<PlaybackCubit>().togglePlayPause();
                },
                onNext: () => context.read<PlaybackCubit>().playNext(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAtlasHeader(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    const months = [
      'ЯНВАРЯ',
      'ФЕВРАЛЯ',
      'МАРТА',
      'АПРЕЛЯ',
      'МАЯ',
      'ИЮНЯ',
      'ИЮЛЯ',
      'АВГУСТА',
      'СЕНТЯБРЯ',
      'ОКТЯБРЯ',
      'НОЯБРЯ',
      'ДЕКАБРЯ',
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1320),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'MUSICO   /   SOUND ATLAS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.45,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Поиск музыки',
                    onPressed: () => context.go('/search'),
                    icon: const Icon(Icons.search_rounded),
                  ),
                  IconButton(
                    tooltip: 'Уведомления',
                    onPressed: () => context.push('/notifications'),
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                  IconButton(
                    tooltip: 'Профиль и настройки',
                    onPressed: () => context.go('/account'),
                    icon: const Icon(Icons.person_outline_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      'Слушай город\nпо-своему.',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontSize: 36,
                        height: .99,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.7,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'АЛМАТЫ\n${now.day.toString().padLeft(2, '0')} / ${months[now.month - 1]}',
                    textAlign: TextAlign.right,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .75,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _SoundAtlasCard(
                onTap: () => context.go('/venues'),
                reduceMotion: MediaQuery.of(context).disableAnimations,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _AtlasQuickLink(
                    number: '01',
                    title: 'Избранное',
                    icon: Icons.favorite_rounded,
                    onTap: () => context.go('/library?tab=favorites'),
                  ),
                  const SizedBox(width: 9),
                  _AtlasQuickLink(
                    number: '02',
                    title: 'История',
                    icon: Icons.history_rounded,
                    onTap: () => context.go('/library?tab=history'),
                  ),
                  const SizedBox(width: 9),
                  _AtlasQuickLink(
                    number: '03',
                    title: 'Плейлисты',
                    icon: Icons.queue_music_rounded,
                    onTap: () => context.go('/library?tab=playlists'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppleMusicCard(BuildContext context) => Material(
    color: const Color(0xFF261820),
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      key: const Key('home-apple-music'),
      onTap: () => context.push('/apple-music'),
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF6B7D), Color(0xFF9B46F5)],
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(Icons.apple, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Apple Music',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Поиск каталога и воспроизведение по подписке',
                    style: TextStyle(color: AppTheme.mutedText, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppTheme.accent,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildRecommendations(BuildContext context) {
    final provider = context.watch<MusicDataProvider>();
    if (provider.isLoading && provider.tracks.isEmpty) {
      return const SizedBox(
        height: 176,
        child: Center(child: CircularProgressIndicator(color: AppTheme.accent)),
      );
    }
    final recommendations = _recommender.recommend(
      candidates: provider.tracks,
      favorites: provider.favoriteTracks,
      recentlyPlayed: provider.recentlyPlayed,
      limit: 10,
    );
    if (recommendations.isEmpty) {
      return _DiscoveryPrompt(
        title: provider.tracks.isEmpty
            ? 'Каталог пока пуст'
            : 'Добавь пару любимых треков',
        subtitle: provider.tracks.isEmpty
            ? 'Потяни вниз, чтобы обновить каталог.'
            : 'Мы подберём музыку по любимым жанрам и артистам.',
        icon: provider.tracks.isEmpty
            ? Icons.library_music_outlined
            : Icons.auto_awesome_rounded,
        onTap: provider.tracks.isEmpty
            ? () => unawaited(provider.loadAllData())
            : () => context.go('/library'),
      );
    }
    return SizedBox(
      height: 222,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: recommendations.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) => _RecommendationCard(
          recommendation: recommendations[index],
          onTap: () async {
            final id = recommendations[index].track['id'] as int?;
            if (id == null) return;
            await context.read<PlaybackCubit>().playTracks(provider.tracks, id);
            if (context.mounted) context.push('/player/$id');
          },
        ),
      ),
    );
  }

  Widget _buildRecentlyPlayed(BuildContext context) {
    final musicProvider = Provider.of<MusicDataProvider>(context);
    final recentlyPlayed = musicProvider.recentlyPlayed;

    if (musicProvider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.accent),
      );
    }

    if (recentlyPlayed.isEmpty) {
      return const Center(
        child: Text(
          'Пока нет прослушанных треков',
          style: TextStyle(color: AppTheme.mutedText),
        ),
      );
    }

    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: recentlyPlayed.length,
        itemBuilder: (context, index) {
          final track = recentlyPlayed[index];
          return TrackListItem(
            id: track['id'],
            title: track['name'] ?? 'Unknown Track',
            artist: track['artist'] ?? 'Unknown Artist',
            coverUrl: track['coverImageUrl'],
            onTap: () {
              context.push('/player/${track['id']}');
            },
          );
        },
      ),
    );
  }

  Widget _buildTrackCatalog(BuildContext context) {
    final provider = context.watch<MusicDataProvider>();
    if (provider.tracks.isEmpty) {
      return Text(
        provider.errorMessage.isNotEmpty
            ? provider.errorMessage
            : 'Каталог пока пуст.',
        style: const TextStyle(color: AppTheme.mutedText),
      );
    }
    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: provider.tracks.length + (provider.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= provider.tracks.length) {
            return const SizedBox(
              width: 72,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final track = provider.tracks[index];
          return TrackListItem(
            id: track['id'],
            title: track['name'] as String? ?? 'Unknown Track',
            artist: track['artist'] as String? ?? 'Unknown Artist',
            coverUrl: track['coverImageUrl'] as String?,
            onTap: () async {
              await context.read<PlaybackCubit>().playTracks(
                provider.tracks,
                track['id'] as int,
              );
              if (context.mounted) {
                context.push('/player/${track['id']}');
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildPopularArtists(BuildContext context) {
    final artists = context
        .watch<MusicDataProvider>()
        .tracks
        .map((track) => track['artist'] as String? ?? '')
        .where((artist) => artist.isNotEmpty)
        .toSet()
        .toList();
    if (artists.isEmpty) {
      return const Text(
        'Добавьте треки в каталог, чтобы увидеть исполнителей.',
        style: TextStyle(color: AppTheme.mutedText),
      );
    }
    return SizedBox(
      height: 160,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: artists.length,
        itemBuilder: (context, index) {
          final artist = artists[index];
          return SizedBox(
            width: 132,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () =>
                    context.go('/search?q=${Uri.encodeQueryComponent(artist)}'),
                child: Padding(
                  padding: const EdgeInsets.only(right: 12, bottom: 8),
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 54,
                        backgroundColor: AppTheme.elevatedSurface,
                        child: Icon(
                          Icons.person,
                          size: 44,
                          color: AppTheme.mutedText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        artist,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

class _SoundAtlasCard extends StatelessWidget {
  const _SoundAtlasCard({required this.onTap, required this.reduceMotion});

  final VoidCallback onTap;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: const Key('atlas-event-teaser'),
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: SizedBox(
          height: 194,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: CustomPaint(painter: _AtlasContours()),
              ),
              Positioned(
                top: 15,
                left: 17,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.canvas.withValues(alpha: .7),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    'CITY FREQUENCY    /    01',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppTheme.accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 19,
                right: 19,
                bottom: 16,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Площадки и\nживая афиша',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              height: 1.02,
                              letterSpacing: -.7,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Концерты — из официального Ticketon',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedScale(
                      scale: reduceMotion ? 1 : .96,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 900),
                      curve: Curves.easeInOut,
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_outward_rounded,
                          color: AppTheme.canvas,
                          size: 25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AtlasContours extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var index = 0; index < 8; index++) {
      final offset = index * 14.0;
      final path = Path()
        ..moveTo(size.width * .37 + offset, -15)
        ..cubicTo(
          size.width * .29 + offset,
          size.height * .34,
          size.width * .82 - offset * .3,
          size.height * .56,
          size.width * .66 - offset * .2,
          size.height + 15,
        );
      paint.color = (index.isEven ? AppTheme.accent : const Color(0xFFB9B0FF))
          .withValues(alpha: .14 - index * .009);
      canvas.drawPath(path, paint);
    }
    paint
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: .055);
    for (var index = 0; index < 5; index++) {
      final x = size.width * .72 + index * 17.0;
      canvas.drawLine(Offset(x, 0), Offset(x - 34, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AtlasQuickLink extends StatelessWidget {
  const _AtlasQuickLink({
    required this.number,
    required this.title,
    required this.icon,
    required this.onTap,
  });

  final String number;
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 9, 8, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    number,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  Icon(icon, size: 16, color: AppTheme.accent),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.recommendation,
    required this.onTap,
  });

  final MusicRecommendation recommendation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final track = recommendation.track;
    final imageUrl = track['coverImageUrl'] as String?;
    return SizedBox(
      width: 244,
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: imageUrl == null || imageUrl.isEmpty
                          ? const _RecommendationArtwork()
                          : Image.network(
                              imageUrl,
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const _RecommendationArtwork(),
                            ),
                    ),
                    const Spacer(),
                    IconButton.filled(
                      tooltip: 'Воспроизвести ${track['name'] ?? 'трек'}',
                      onPressed: onTap,
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        foregroundColor: const Color(0xFF062016),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  track['name'] as String? ?? 'Трек',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  track['artist'] as String? ?? 'Исполнитель',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Text(
                  recommendation.reason,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppTheme.accent, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecommendationArtwork extends StatelessWidget {
  const _RecommendationArtwork();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 58,
    height: 58,
    child: ColoredBox(
      color: AppTheme.elevatedSurface,
      child: Icon(Icons.music_note_rounded, color: AppTheme.accent),
    ),
  );
}

class _DiscoveryPrompt extends StatelessWidget {
  const _DiscoveryPrompt({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.surface,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.accent, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: AppTheme.accent),
          ],
        ),
      ),
    ),
  );
}
