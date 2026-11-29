import 'package:flutter/material.dart';
import '../themes/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../features/player/playback_cubit.dart';
import '../providers/music_data_provider.dart';
import '../widgets/mini_player.dart';
import '../widgets/track_artwork.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  TabController? _tabController;
  bool _isSearching = false;
  String _searchQuery = '';
  Timer? _debounce;
  int _searchVersion = 0;
  String _searchNotice = '';
  bool _identityInitialized = false;
  String? _observedUserId;

  Map<String, dynamic> _searchResults = {
    'tracks': [],
    'playlists': [],
    'artists': [],
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchController.addListener(_onSearchChanged);
    if (widget.initialQuery.trim().isNotEmpty) {
      _searchController.text = widget.initialQuery.trim();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final music = context.read<MusicDataProvider>();
      if (music.isSignedIn) music.loadFavoriteTracks();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.watch<MusicDataProvider>().currentUserId;
    if (_identityInitialized && userId != _observedUserId) {
      _debounce?.cancel();
      _searchVersion++;
      _searchController.removeListener(_onSearchChanged);
      _searchController.clear();
      _searchController.addListener(_onSearchChanged);
      _searchQuery = '';
      _searchNotice = '';
      _isSearching = false;
      _searchResults = {'tracks': [], 'playlists': [], 'artists': []};
    }
    _identityInitialized = true;
    _observedUserId = userId;
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _debounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    final query = _searchController.text.trim();
    final version = ++_searchVersion;
    setState(() {
      _searchQuery = query.length >= 2 ? query : '';
      _isSearching = query.length >= 2;
      _searchNotice = '';
      _searchResults = {'tracks': [], 'playlists': [], 'artists': []};
    });
    if (query.length < 2) return;
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _performSearch(query, version),
    );
  }

  void _submitSearch(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.length < 2) return;
    final version = ++_searchVersion;
    setState(() {
      _searchQuery = query;
      _isSearching = true;
      _searchNotice = '';
    });
    _performSearch(query, version);
  }

  Future<void> _performSearch(String query, int version) async {
    if (!mounted || version != _searchVersion) return;
    final music = context.read<MusicDataProvider>();
    final userId = music.currentUserId;
    final results = await music.searchMusic(query);
    if (!mounted || version != _searchVersion || userId != music.currentUserId)
      return;
    setState(() {
      _searchResults = results;
      _searchNotice = music.errorMessage;
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final playback = context.watch<PlaybackCubit>().state;
    final currentTrack = playback.currentTrack;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextField(
                    controller: _searchController,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurface,
                    ),
                    cursorColor: colors.primary,
                    decoration: InputDecoration(
                      hintText: 'Поиск треков, исполнителей и плейлистов',
                      hintStyle: TextStyle(color: colors.onSurfaceVariant),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: colors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: colors.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                    textInputAction: TextInputAction.search,
                    onSubmitted: _submitSearch,
                  ),
                ),

                if (_searchNotice.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      _searchNotice,
                      style: TextStyle(color: colors.error),
                    ),
                  ),

                // Tab bar
                if (_searchQuery.isNotEmpty)
                  TabBar(
                    controller: _tabController,
                    indicatorColor: colors.primary,
                    tabs: const [
                      Tab(text: 'Треки'),
                      Tab(text: 'Исполнители'),
                      Tab(text: 'Плейлисты'),
                    ],
                    labelColor: colors.onSurface,
                    unselectedLabelColor: colors.onSurfaceVariant,
                  ),

                // Search results or categories
                Expanded(
                  child: _isSearching
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.accent,
                          ),
                        )
                      : _searchQuery.isEmpty
                      ? _buildSearchCategories()
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            // Tracks tab
                            _buildTracksResults(),

                            // Artists tab
                            _buildArtistsResults(),

                            // Playlists tab
                            _buildPlaylistsResults(),
                          ],
                        ),
                ),

                // Space for bottom navigation and mini-player
                SizedBox(height: currentTrack != null ? 130 : 60),
              ],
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

  // Search categories grid (when not searching)
  Widget _buildSearchCategories() {
    final colors = Theme.of(context).colorScheme;
    final categories = <(String, Color, IconData)>[
      ('Pop', const Color(0xFFCC3979), Icons.graphic_eq_rounded),
      ('Rock', const Color(0xFF7A55C7), Icons.graphic_eq_rounded),
      ('Hip Hop', const Color(0xFFD17D35), Icons.mic_external_on_rounded),
      ('Electronic', const Color(0xFF287C91), Icons.sensors_rounded),
      ('R&B', const Color(0xFF9D4F68), Icons.favorite_rounded),
      ('Classical', const Color(0xFF43877B), Icons.piano_rounded),
      ('Jazz', const Color(0xFFB08A39), Icons.slow_motion_video_rounded),
      ('Metal', const Color(0xFF52656C), Icons.bolt_rounded),
      ('Folk', const Color(0xFF95614A), Icons.park_rounded),
      ('Indie', const Color(0xFF4C63A8), Icons.album_rounded),
    ];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Найди своё звучание',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 5),
          Text(
            'Выбери жанр или ищи конкретный трек',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.0,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final (name, color, icon) = categories[index];
                return Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      _searchController.text = name;
                      _submitSearch(_searchController.text);
                    },
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            color,
                            Color.lerp(color, colors.surface, .55)!,
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .10),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -14,
                            top: -18,
                            child: Icon(
                              icon,
                              size: 94,
                              color: Colors.white.withValues(alpha: .12),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  icon,
                                  size: 22,
                                  color: Colors.white.withValues(alpha: .88),
                                ),
                                Text(
                                  name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17,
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
              },
            ),
          ),
        ],
      ),
    );
  }

  // Tracks results
  Widget _buildTracksResults() {
    final tracks = _searchResults['tracks'] as List<dynamic>;
    final favoriteIds = context
        .watch<MusicDataProvider>()
        .favoriteTracks
        .map((track) => track['id'])
        .toSet();

    if (tracks.isEmpty) {
      return _buildEmptyResults('Треки не найдены');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: tracks.length,
      itemBuilder: (context, index) {
        final track = tracks[index];
        final isFavorite = favoriteIds.contains(track['id']);
        return ListTile(
          leading: SizedBox.square(
            dimension: 50,
            child: TrackArtwork(
              imageUrl:
                  (track['coverImageUrl'] ?? track['cover_image_url'])
                      as String?,
              title: track['name'] as String? ?? 'Трек',
              artist: track['artist'] as String? ?? 'Исполнитель',
              borderRadius: 5,
              showLabel: false,
            ),
          ),
          title: Text(
            track['name'] ?? 'Unknown Track',
            style: const TextStyle(color: Colors.white),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            track['artist'] ?? 'Unknown Artist',
            style: TextStyle(color: AppTheme.mutedText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: track['source'] == 'jamendo'
              ? const Text(
                  'JAMENDO',
                  style: TextStyle(
                    color: AppTheme.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                )
              : IconButton(
                  tooltip: isFavorite ? 'Убрать из избранного' : 'В избранное',
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? AppTheme.accent : AppTheme.mutedText,
                  ),
                  onPressed: () async {
                    await context.read<MusicDataProvider>().toggleFavorite(
                      track['id'] as int,
                    );
                    if (!mounted) return;
                    final music = context.read<MusicDataProvider>();
                    if (music.errorMessage.isNotEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(music.errorMessage)),
                      );
                    }
                  },
                ),
          onTap: () {
            context.read<PlaybackCubit>().playTracks(
              List<Map<String, dynamic>>.from(_searchResults['tracks'] as List),
              track['id'] as int,
            );
            context.push('/player/${track['id']}');
          },
        );
      },
    );
  }

  // Artists results
  Widget _buildArtistsResults() {
    final artists = _searchResults['artists'] as List<dynamic>;

    if (artists.isEmpty) {
      return _buildEmptyResults('Исполнители не найдены');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final artist = artists[index];
        return ListTile(
          leading: CircleAvatar(
            radius: 25,
            backgroundColor: AppTheme.elevatedSurface,
            child: const Icon(Icons.person, color: Colors.white),
          ),
          title: Text(
            artist ?? 'Unknown Artist',
            style: const TextStyle(color: Colors.white),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () {
            _searchController.text = artist as String;
            _tabController?.animateTo(0);
            _submitSearch(artist);
          },
        );
      },
    );
  }

  // Playlists results
  Widget _buildPlaylistsResults() {
    final playlists = _searchResults['playlists'] as List<dynamic>;

    if (playlists.isEmpty) {
      return _buildEmptyResults('Плейлисты не найдены');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: playlists.length,
      itemBuilder: (context, index) {
        final playlist = playlists[index];
        return ListTile(
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              image: (playlist['imageUrl'] ?? playlist['image_url']) != null
                  ? DecorationImage(
                      image: NetworkImage(
                        playlist['imageUrl'] ?? playlist['image_url'],
                      ),
                      fit: BoxFit.cover,
                    )
                  : null,
              color: AppTheme.elevatedSurface,
            ),
            child: (playlist['imageUrl'] ?? playlist['image_url']) == null
                ? const Icon(Icons.playlist_play, color: Colors.white)
                : null,
          ),
          title: Text(
            playlist['name'] ?? 'Unknown Playlist',
            style: const TextStyle(color: Colors.white),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${playlist['trackCount'] ?? playlist['track_count'] ?? 0} tracks',
            style: TextStyle(color: AppTheme.mutedText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () {
            context.push('/playlist/${playlist['id']}');
          },
        );
      },
    );
  }

  // Empty results
  Widget _buildEmptyResults(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, color: AppTheme.elevatedSurface, size: 70),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: AppTheme.mutedText, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
