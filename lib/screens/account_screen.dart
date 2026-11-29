import 'dart:async';
import 'package:flutter/material.dart';
import '../themes/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import '../features/player/playback_cubit.dart';
import '../data/theme_provider.dart';
import '../data/supabase_config.dart';
import '../data/device_info_service.dart';
import '../data/local_music_cache.dart';
import '../providers/music_data_provider.dart';
import '../providers/audio_player_provider.dart';
import '../widgets/mini_player.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({Key? key}) : super(key: key);

  @override
  _AccountScreenState createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isEditing = false;
  String? _userName;
  String? _userEmail;
  String? _profileImageUrl;

  // Контроллеры для текстовых полей
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _imageUrlController = TextEditingController();
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // Данные для статистики
  Map<String, dynamic> _userStats = {
    'favoriteGenres': <String, int>{},
    'topArtists': <String, int>{},
    'playlistsCount': 0,
    'favoritesCount': 0,
    'recentlyPlayedCount': 0,
  };

  // Настройки пользователя
  Map<String, dynamic> _userSettings = {'language': 'Русский'};

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();
    _fetchUserStatistics();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _imageUrlController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<String?> _getCurrentUserId() async => SupabaseConfig.isConfigured
      ? Supabase.instance.client.auth.currentUser?.id
      : null;

  void _loadUserData() async {
    try {
      final userId = await _getCurrentUserId();
      if (!mounted) return;
      if (userId == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      final user = SupabaseConfig.isConfigured
          ? Supabase.instance.client.auth.currentUser
          : null;
      final userData = user == null
          ? null
          : await Supabase.instance.client
                .from('profiles')
                .select()
                .eq('id', user.id)
                .maybeSingle();
      if (userData != null && user != null) {
        setState(() {
          _userName =
              userData['display_name'] ?? user.userMetadata?['display_name'];
          _userEmail = user.email;

          // Предположим, что у нас есть аватар из gravatar или подобного сервиса
          // В реальном приложении здесь будет реальный URL из базы данных
          _profileImageUrl = userData['avatar_url'];

          // Заполняем контроллеры текущими значениями
          _nameController.text = _userName ?? '';
          _emailController.text = _userEmail ?? '';
          _imageUrlController.text = _profileImageUrl ?? '';

          // Если есть настройки, заполняем их
          _userSettings['language'] = _mapLanguage(userData['language']);

          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      debugPrint('Could not load profile (${e.runtimeType}).');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Произошла ошибка: $e')));
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Преобразование языкового кода в читаемое название
  String _mapLanguage(String? langCode) {
    switch (langCode) {
      case 'ru':
        return 'Русский';
      case 'en':
        return 'English';
      case 'kk':
        return 'Қазақша';
      default:
        return 'Русский';
    }
  }

  // Получение статистики пользователя
  void _fetchUserStatistics() async {
    try {
      final userId = await _getCurrentUserId();
      if (userId == null) return;
      final music = context.read<MusicDataProvider>();
      await Future.wait([
        music.loadUserPlaylists(),
        music.loadFavoriteTracks(),
        music.loadRecentlyPlayed(),
      ]);
      if (!mounted) return;
      final favorites = music.favoriteTracks;
      final history = music.recentlyPlayed;
      setState(() {
        _userStats = {
          'favoriteGenres': _countValues(favorites, 'genre'),
          'topArtists': _countValues(history, 'artist'),
          'playlistsCount': music.userPlaylists.length,
          'favoritesCount': favorites.length,
          'recentlyPlayedCount': history.length,
        };
      });
    } catch (e) {
      debugPrint('Could not load account library summary (${e.runtimeType}).');
    }
  }

  Map<String, int> _countValues(List<Map<String, dynamic>> tracks, String key) {
    final counts = <String, int>{};
    for (final track in tracks) {
      final value = track[key];
      if (value is! String || value.trim().isEmpty) continue;
      counts.update(value.trim(), (count) => count + 1, ifAbsent: () => 1);
    }
    final entries = counts.entries.toList()
      ..sort((first, second) => second.value.compareTo(first.value));
    return Map.fromEntries(entries.take(5));
  }

  void _toggleEditMode() {
    setState(() {
      _isEditing = !_isEditing;

      // Если выходим из режима редактирования, сбрасываем значения контроллеров
      if (!_isEditing) {
        _nameController.text = _userName ?? '';
        _emailController.text = _userEmail ?? '';
        _imageUrlController.text = _profileImageUrl ?? '';

        // Очистить поля пароля
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      }
    });
  }

  Future<void> _saveProfile() async {
    final displayName = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (displayName.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Имя и email не могут быть пустыми.')),
      );
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Проверьте формат email.')));
      return;
    }
    final passwordValues = [
      _currentPasswordController.text,
      _newPasswordController.text,
      _confirmPasswordController.text,
    ];
    final changingPassword = passwordValues.any((value) => value.isNotEmpty);
    if (changingPassword && passwordValues.any((value) => value.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните все поля смены пароля.')),
      );
      return;
    }
    if (changingPassword &&
        _newPasswordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Новые пароли не совпадают.')),
      );
      return;
    }
    if (changingPassword && _newPasswordController.text.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Новый пароль должен быть не короче 8 символов.'),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Обновляем профиль
      if (!SupabaseConfig.isConfigured)
        throw StateError('Supabase is not configured.');
      final client = Supabase.instance.client;
      final emailChanged = client.auth.currentUser?.email != email;
      if (changingPassword) {
        final currentEmail = client.auth.currentUser?.email;
        if (currentEmail == null) {
          throw StateError(
            'Смена пароля доступна для аккаунта с email и паролем.',
          );
        }
        await client.auth.signInWithPassword(
          email: currentEmail,
          password: _currentPasswordController.text,
        );
        await client.auth.updateUser(
          UserAttributes(password: _newPasswordController.text),
        );
        if (!mounted) return;
      }
      await client.auth.updateUser(
        UserAttributes(email: email, data: {'display_name': displayName}),
      );
      await client.from('profiles').upsert({
        'id': client.auth.currentUser!.id,
        'display_name': displayName,
        'avatar_url': _imageUrlController.text.trim().isEmpty
            ? null
            : _imageUrlController.text.trim(),
        'language': _getLanguageCode(_userSettings['language']),
      });

      // Обновляем данные в UI
      if (!mounted) return;
      setState(() {
        _userName = displayName;
        _userEmail = client.auth.currentUser?.email;
        if (_imageUrlController.text.isNotEmpty) {
          _profileImageUrl = _imageUrlController.text;
        }
        _isEditing = false;
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            emailChanged
                ? 'Профиль обновлён. Подтверди новый email по ссылке из письма.'
                : 'Профиль успешно обновлён.',
          ),
        ),
      );

      // Очистить поля пароля
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    } catch (e) {
      if (!mounted) return;
      debugPrint('Could not save profile (${e.runtimeType}).');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Произошла ошибка: $e')));
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Получение кода языка из читаемого названия
  String _getLanguageCode(String language) {
    switch (language) {
      case 'Русский':
        return 'ru';
      case 'English':
        return 'en';
      case 'Қазақша':
        return 'kk';
      default:
        return 'ru';
    }
  }

  Future<void> _logout() async {
    try {
      if (SupabaseConfig.isConfigured)
        await Supabase.instance.client.auth.signOut();
      context.go('/login');
    } catch (e) {
      print('Ошибка при выходе: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка при выходе: $e')));
    }
  }

  // Визуализация жанров
  Widget _buildGenresVisualization() {
    final Map<String, int> genres =
        _userStats['favoriteGenres'] as Map<String, int>;
    final List<Color> colors = [
      Colors.red,
      AppTheme.accent,
      Colors.blue,
      Colors.amber,
      Colors.purple,
    ];

    return Column(
      children: [
        for (int i = 0; i < genres.entries.length; i++)
          _buildGenreBar(
            genres.keys.elementAt(i),
            genres.values.elementAt(i),
            colors[i % colors.length],
          ),
      ],
    );
  }

  // Полоса для визуализации жанра
  Widget _buildGenreBar(String genre, int count, Color color) {
    // Находим максимальное значение для масштабирования
    final int maxValue = (_userStats['favoriteGenres'] as Map<String, int>)
        .values
        .reduce(max);
    final double percentage = maxValue == 0 ? 0 : count / maxValue;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                genre,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Spacer(),
              Text(
                count.toString(),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Container(
            height: 8,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: percentage,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Визуализация прослушиваний по дням недели
  @override
  Widget build(BuildContext context) {
    final playback = context.watch<PlaybackCubit>().state;
    final currentTrack = playback.currentTrack;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Мягкий акцентный свет вместо яркой заливки всей шапки.
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: const Alignment(0, -.35),
                colors: [
                  AppTheme.accent.withValues(alpha: .12),
                  theme.scaffoldBackgroundColor,
                ],
              ),
            ),
          ),

          // Основной контент
          _isLoading
              ? Center(child: CircularProgressIndicator(color: AppTheme.accent))
              : SafeArea(
                  child: Column(
                    children: [
                      // Шапка с аватаром и именем
                      _buildProfileHeader(),

                      // Табы
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant.withValues(
                              alpha: .42,
                            ),
                          ),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          dividerColor: Colors.transparent,
                          indicator: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: AppTheme.accent,
                          ),
                          labelColor: const Color(0xFF062016),
                          unselectedLabelColor:
                              theme.colorScheme.onSurfaceVariant,
                          labelStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                          tabs: const [
                            Tab(text: 'Профиль'),
                            Tab(text: 'Статистика'),
                            Tab(text: 'Настройки'),
                          ],
                        ),
                      ),

                      // Контент табов
                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            // Таб профиля
                            _buildProfileTab(),

                            // Таб статистики
                            _buildStatsTab(),

                            // Таб настроек
                            _buildSettingsTab(),
                          ],
                        ),
                      ),

                      // Пространство для мини-плеера
                      SizedBox(height: currentTrack != null ? 80 : 0),
                    ],
                  ),
                ),

          // Мини-плеер
          if (currentTrack != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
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
              ),
            ),
        ],
      ),
    );
  }

  // Шапка профиля
  Widget _buildProfileHeader() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: _isEditing ? 'Отменить редактирование' : 'Назад',
            onPressed: () {
              if (_isEditing) {
                _toggleEditMode();
              } else if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
            icon: Icon(
              _isEditing ? Icons.close_rounded : Icons.arrow_back_rounded,
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                _isEditing ? 'Редактировать профиль' : 'Профиль',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 19),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: _isEditing ? 'Сохранить профиль' : 'Редактировать профиль',
            onPressed: _isEditing ? _saveProfile : _toggleEditMode,
            style: IconButton.styleFrom(
              backgroundColor: _isEditing
                  ? AppTheme.accent
                  : theme.colorScheme.surfaceContainerHighest,
              foregroundColor: _isEditing
                  ? const Color(0xFF062016)
                  : theme.colorScheme.onSurface,
            ),
            icon: Icon(_isEditing ? Icons.check_rounded : Icons.edit_rounded),
          ),
        ],
      ),
    );
  }

  // Таб профиля
  Widget _buildProfileTab() {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        // Аватар пользователя
        Center(
          child: Stack(
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest,
                backgroundImage: _profileImageUrl != null
                    ? NetworkImage(_profileImageUrl!)
                    : null,
                child: _profileImageUrl == null
                    ? Icon(
                        Icons.person,
                        size: 60,
                        color: Theme.of(context).colorScheme.onSurface,
                      )
                    : null,
              ),
              if (_isEditing)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.edit,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 20),

        // Имя пользователя
        if (_isEditing)
          TextField(
            controller: _nameController,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            decoration: InputDecoration(
              labelText: 'Имя',
              labelStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              prefixIcon: Icon(
                Icons.person,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          Center(
            child: Text(
              _userName ?? 'Пользователь',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        SizedBox(height: 10),

        // Email пользователя
        if (_isEditing)
          TextField(
            controller: _emailController,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            decoration: InputDecoration(
              labelText: 'Email',
              labelStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              prefixIcon: Icon(
                Icons.email,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          Center(
            child: Text(
              _userEmail ?? 'email@example.com',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 16,
              ),
            ),
          ),
        SizedBox(height: 20),

        // URL изображения (только в режиме редактирования)
        if (_isEditing)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'URL аватара',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 10),
              TextField(
                controller: _imageUrlController,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                decoration: InputDecoration(
                  labelText: 'URL изображения',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(
                    Icons.image,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(height: 30),

              // Секция изменения пароля
              Text(
                'Изменить пароль',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 10),
              TextField(
                controller: _currentPasswordController,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Текущий пароль',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(
                    Icons.lock,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(height: 10),
              TextField(
                controller: _newPasswordController,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Новый пароль',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(
                    Icons.lock_open,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(height: 10),
              TextField(
                controller: _confirmPasswordController,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Подтвердите новый пароль',
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(
                    Icons.lock_open,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          )
        else
          Column(
            children: [
              // Плитки с информацией о профиле
              _buildInfoTile(
                icon: Icons.playlist_play,
                title: 'Плейлистов',
                value: _userStats['playlistsCount'].toString(),
                color: Colors.blue,
              ),
              SizedBox(height: 10),
              _buildInfoTile(
                icon: Icons.favorite,
                title: 'Избранных треков',
                value: _userStats['favoritesCount'].toString(),
                color: Colors.red,
              ),
              SizedBox(height: 10),
              _buildInfoTile(
                icon: Icons.history,
                title: 'Прослушано треков',
                value: _userStats['recentlyPlayedCount'].toString(),
                color: Colors.amber,
              ),
              SizedBox(height: 10),
            ],
          ),

        // Кнопка выхода
        SizedBox(height: 40),
        if (!_isEditing)
          ElevatedButton.icon(
            onPressed: _logout,
            icon: Icon(Icons.logout),
            label: Text('Выйти'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
      ],
    );
  }

  // Таб статистики
  Widget _buildStatsTab() {
    final artists = _userStats['topArtists'] as Map<String, int>;
    final genres = _userStats['favoriteGenres'] as Map<String, int>;

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        // Общая статистика прослушиваний
        Text(
          'Статистика прослушиваний',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'В избранном',
                value: _userStats['favoritesCount'].toString(),
                icon: Icons.favorite_outline,
                color: Colors.pinkAccent,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                title: 'В истории',
                value: _userStats['recentlyPlayedCount'].toString(),
                icon: Icons.music_note,
                color: AppTheme.accent,
              ),
            ),
          ],
        ),

        // Диаграмма жанров
        SizedBox(height: 30),
        Text(
          'Любимые жанры',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
          ),
          child: genres.isEmpty
              ? Text(
                  'Добавь треки в избранное, чтобы увидеть любимые жанры.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                )
              : _buildGenresVisualization(),
        ),

        // Топ исполнителей
        SizedBox(height: 30),
        Text(
          'Топ исполнителей',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        if (artists.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'История пока пуста. После прослушивания здесь появятся исполнители.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          ...artists.entries.map(
            (entry) =>
                _buildArtistListItem(name: entry.key, count: entry.value),
          ),
      ],
    );
  }

  // Таб настроек
  Widget _buildSettingsTab() {
    final themeProvider = context.watch<ThemeProvider>();
    final isDarkTheme = switch (themeProvider.themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        // Настройки аккаунта
        Text(
          'Настройки аккаунта',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        _buildSettingsTile(
          icon: Icons.language,
          title: 'Язык',
          value: _userSettings['language'],
          onTap: () {
            _showLanguageDialog();
          },
        ),
        SizedBox(height: 10),
        ListTile(
          leading: const Icon(Icons.compare_arrows),
          title: const Text('Примеры управления состоянием'),
          subtitle: const Text('setState, InheritedWidget и Provider'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/coursework/state-management'),
        ),
        _buildSwitchTile(
          icon: Icons.dark_mode,
          title: 'Темная тема',
          value: isDarkTheme,
          onChanged: (bool value) {
            themeProvider.setTheme(value ? ThemeMode.dark : ThemeMode.light);
          },
        ),

        // Настройки воспроизведения
        SizedBox(height: 30),
        Text(
          'Настройки воспроизведения',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        Consumer<AudioPlayerAlternativeProvider>(
          builder: (context, player, _) => SwitchListTile(
            secondary: const Icon(Icons.fast_forward, color: AppTheme.accent),
            title: Text(
              'Автоматически включать следующий трек',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
            value: player.autoPlayNextEnabled,
            onChanged: player.setAutoPlayNextEnabled,
            activeColor: AppTheme.accent,
          ),
        ),

        // Дополнительные настройки
        SizedBox(height: 30),
        Text(
          'Дополнительно',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        ListTile(
          leading: Icon(Icons.battery_std, color: AppTheme.accent),
          title: Text(
            'Заряд батареи',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          trailing: FutureBuilder<int?>(
            future: DeviceInfoService().batteryLevel(),
            builder: (context, snapshot) => Text(
              snapshot.hasError || snapshot.data == null
                  ? 'Недоступно'
                  : '${snapshot.data}%',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        if (const {
          TargetPlatform.android,
          TargetPlatform.iOS,
        }.contains(defaultTargetPlatform))
          Consumer<AudioPlayerAlternativeProvider>(
            builder: (context, player, _) => SwitchListTile(
              secondary: const Icon(Icons.vibration, color: AppTheme.accent),
              title: Text(
                'Переключать трек встряхиванием',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              subtitle: Text(
                'Сильное встряхивание включает следующую композицию',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              value: player.shakeToSkipEnabled,
              onChanged: player.setShakeToSkipEnabled,
              activeColor: AppTheme.accent,
            ),
          ),
        _buildActionTile(
          icon: Icons.delete,
          title: 'Очистить кэш',
          subtitle: 'Удалить кэш каталога и обложек',
          onTap: _showClearCacheDialog,
        ),
        SizedBox(height: 10),
        _buildActionTile(
          icon: Icons.info_outline,
          title: 'О приложении',
          subtitle: 'Версия 1.0.0',
          onTap: () {
            _showAboutDialog();
          },
        ),

        SizedBox(height: 30),
      ],
    );
  }

  // Карточка с информацией о пользователе
  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Карточка с рекомендацией
  // Карточка с еженедельным дайджестом
  // Карточка статистики
  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // Элемент списка артистов
  Widget _buildArtistListItem({required String name, required int count}) {
    return Container(
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest,
            child: Text(
              name.substring(0, 1).toUpperCase(),
              style: const TextStyle(color: AppTheme.accent),
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '$count записей в недавней истории',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Элемент настроек
  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.onSurface,
              size: 24,
            ),
            SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 16,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
            SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_ios,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // Элемент настроек с переключателем
  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.onSurface, size: 24),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 16,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppTheme.accent,
          ),
        ],
      ),
    );
  }

  // Элемент настроек с действием
  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.onSurface,
              size: 24,
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // Диалог выбора языка
  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
          title: Text(
            'Выберите язык',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLanguageOption('Русский'),
              _buildLanguageOption('English'),
              _buildLanguageOption('Қазақша'),
            ],
          ),
        );
      },
    );
  }

  // Опция выбора языка
  Widget _buildLanguageOption(String language) {
    return ListTile(
      title: Text(
        language,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
      ),
      trailing: _userSettings['language'] == language
          ? Icon(Icons.check, color: AppTheme.accent)
          : null,
      onTap: () {
        setState(() {
          _userSettings['language'] = language;
        });
        final locale = switch (language) {
          'English' => const Locale('en'),
          'Қазақша' => const Locale('kk'),
          _ => const Locale('ru'),
        };
        unawaited(context.read<ThemeProvider>().setLocale(locale));
        Navigator.pop(context);
      },
    );
  }

  // Диалог выбора качества аудио
  // Опция выбора качества аудио
  // Диалог очистки кэша
  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
          title: Text(
            'Очистить кэш?',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          content: Text(
            'Это действие удалит все временные файлы, но сохранит ваши плейлисты и настройки.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Отмена',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await context.read<LocalMusicCache>().clearCatalogCache();
                  await DefaultCacheManager().emptyCache();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Кэш каталога и обложек очищен'),
                    ),
                  );
                } catch (_) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Не удалось очистить кэш.')),
                  );
                }
              },
              child: Text('Очистить', style: TextStyle(color: AppTheme.accent)),
            ),
          ],
        );
      },
    );
  }

  // Диалог "О приложении"
  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
          title: Text(
            'О приложении',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Musico',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Версия 1.0.0',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Музыкальное приложение для воспроизведения, организации и обмена музыкой. Создавайте плейлисты, открывайте новую музыку и наслаждайтесь высоким качеством звучания.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 16),
              Text(
                '© 2025 Justify Team',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Закрыть', style: TextStyle(color: AppTheme.accent)),
            ),
          ],
        );
      },
    );
  }
}
