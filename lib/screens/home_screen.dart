import 'package:flutter/material.dart';
import '../themes/app_theme.dart';
import '../core/responsive_breakpoints.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../features/player/playback_cubit.dart';
import '../providers/music_data_provider.dart';
import '../widgets/mini_player.dart';
import '../widgets/category_header.dart';
import '../widgets/track_list_item.dart';
import '../domain/recommendations/music_recommender.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showAppBarBackground = false;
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
    if (_scrollController.offset > 80 && !_showAppBarBackground) {
      setState(() {
        _showAppBarBackground = true;
      });
    } else if (_scrollController.offset <= 80 && _showAppBarBackground) {
      setState(() {
        _showAppBarBackground = false;
      });
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Доброе утро';
    } else if (hour < 17) {
      return 'Добрый день';
    } else {
      return 'Добрый вечер';
    }
  }

  @override
  Widget build(BuildContext context) {
    final playback = context.watch<PlaybackCubit>().state;
    final musicProvider = Provider.of<MusicDataProvider>(context);
    final currentTrack = playback.currentTrack;
    final screenSize = MediaQuery.of(context).size;
    final contentInset = screenSize.width > 1320
        ? (screenSize.width - 1320) / 2
        : 20.0;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: Stack(
        children: [
          // Gradient background
          Container(
            width: screenSize.width,
            height: screenSize.height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.accent.withValues(alpha: 0.3),
                  AppTheme.canvas.withValues(alpha: 0.95),
                  AppTheme.canvas,
                ],
                stops: [0.0, 0.2, 0.5],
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
                  // App Bar
                  SliverAppBar(
                    backgroundColor: _showAppBarBackground
                        ? AppTheme.canvas.withValues(alpha: 0.9)
                        : Colors.transparent,
                    floating: true,
                    pinned: true,
                    elevation: 0,
                    expandedHeight: 100,
                    flexibleSpace: FlexibleSpaceBar(
                      title: Text(
                        _getGreeting(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                      titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                    ),
                    actions: [
                      IconButton(
                        tooltip: 'Концертные площадки',
                        icon: const Icon(
                          Icons.map_outlined,
                          color: Colors.white,
                        ),
                        onPressed: () => context.push('/venues'),
                      ),
                      IconButton(
                        tooltip: 'Аккаунт и настройки',
                        icon: const Icon(
                          Icons.notifications_none,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          context.push('/notifications');
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.settings_outlined,
                          color: Colors.white,
                        ),
                        onPressed: () => context.push('/account'),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),

                  // Main content
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: contentInset),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Recent Playlists (2x2 grid)
                        const SizedBox(height: 16),
                        _buildRecentGrid(context),
                        const SizedBox(height: 16),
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
                          title: 'Недавно прослушано',
                          onSeeAllPressed: () =>
                              context.go('/library?tab=history'),
                        ),
                        const SizedBox(height: 16),
                        _buildRecentlyPlayed(context),

                        // Made For You
                        const SizedBox(height: 32),
                        CategoryHeader(
                          title: 'Подобрано для тебя',
                          onSeeAllPressed: () => context.go('/search'),
                        ),
                        const SizedBox(height: 16),
                        _buildRecommendations(context),

                        const SizedBox(height: 32),
                        const CategoryHeader(title: 'Каталог музыки'),
                        const SizedBox(height: 16),
                        _buildTrackCatalog(context),

                        // Popular Artists
                        const SizedBox(height: 32),
                        CategoryHeader(
                          title: 'Популярные исполнители',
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

  Widget _buildRecentGrid(BuildContext context) {
    // Curated entry points into the user's real library and catalog.
    final items = [
      {'name': 'Избранное', 'color': Colors.pink[800], 'icon': Icons.favorite},
      {
        'name': 'Недавно прослушано',
        'color': Colors.indigo[600],
        'icon': Icons.history,
      },
      {
        'name': 'Найти музыку',
        'color': Colors.orange[800],
        'icon': Icons.search_rounded,
      },
      {
        'name': 'Мои плейлисты',
        'color': Colors.blue[600],
        'icon': Icons.queue_music_rounded,
      },
    ];

    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: responsiveGridColumns(constraints.maxWidth),
          childAspectRatio: constraints.maxWidth >= 1000 ? 3.2 : 2.5,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final color = items[index]['color'] as Color;
          return Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () {
                switch (index) {
                  case 0:
                    context.go('/library?tab=favorites');
                    break;
                  case 1:
                    context.go('/library?tab=history');
                    break;
                  case 2:
                    context.go('/search');
                    break;
                  case 3:
                    context.go('/library?tab=playlists');
                    break;
                }
              },
              borderRadius: BorderRadius.circular(18),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color.withValues(alpha: 0.86),
                      color.withValues(alpha: 0.45),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Icon(
                        items[index]['icon'] as IconData,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        items[index]['name'] as String,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
          );
        },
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
                      CircleAvatar(
                        radius: 54,
                        backgroundColor: AppTheme.elevatedSurface,
                        child: const Icon(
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
