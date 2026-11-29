import 'package:flutter/foundation.dart';
import 'apple_music_gateway.dart';

class AppleMusicController extends ChangeNotifier {
  AppleMusicController(this._gateway);

  final AppleMusicGateway _gateway;
  bool _isAuthorized = false;
  bool _isConnecting = false;
  bool _isSearching = false;
  bool _isPlaying = false;
  String _errorMessage = '';
  String _query = '';
  int _searchRequest = 0;
  AppleMusicTrack? _currentTrack;
  List<AppleMusicTrack> _results = const [];

  bool get isAuthorized => _isAuthorized;
  bool get isConnecting => _isConnecting;
  bool get isSearching => _isSearching;
  bool get isPlaying => _isPlaying;
  String get errorMessage => _errorMessage;
  String get query => _query;
  AppleMusicTrack? get currentTrack => _currentTrack;
  List<AppleMusicTrack> get results => List.unmodifiable(_results);

  Future<bool> connect() async {
    if (_isConnecting) return false;
    _isConnecting = true;
    _errorMessage = '';
    notifyListeners();
    try {
      _isAuthorized = await _gateway.authorize();
      if (!_isAuthorized) {
        _errorMessage =
            'Ты отменил разрешение на доступ к Apple Music. Его можно дать позже.';
      }
      return _isAuthorized;
    } catch (error) {
      _isAuthorized = false;
      _errorMessage = _userFacingError(error);
      return false;
    } finally {
      _isConnecting = false;
      notifyListeners();
    }
  }

  Future<void> search(String query) async {
    final request = ++_searchRequest;
    final normalized = query.trim();
    _query = normalized;
    _errorMessage = '';
    if (!_isAuthorized) {
      _isSearching = false;
      _results = const [];
      _errorMessage = 'Сначала подключите Apple Music.';
      notifyListeners();
      return;
    }
    if (normalized.isEmpty) {
      _isSearching = false;
      _results = const [];
      notifyListeners();
      return;
    }
    _isSearching = true;
    notifyListeners();
    try {
      final results = await _gateway.search(normalized);
      if (request != _searchRequest) return;
      _results = results;
    } catch (error) {
      if (request != _searchRequest) return;
      _results = const [];
      _errorMessage = _userFacingError(error);
    } finally {
      if (request == _searchRequest) {
        _isSearching = false;
        notifyListeners();
      }
    }
  }

  Future<void> play(AppleMusicTrack track) async {
    if (!_isAuthorized) {
      _errorMessage = 'Сначала подключите Apple Music.';
      notifyListeners();
      return;
    }
    _errorMessage = '';
    notifyListeners();
    try {
      await _gateway.play(track.id);
      _currentTrack = track;
      _isPlaying = true;
    } catch (error) {
      _isPlaying = false;
      _errorMessage = _userFacingError(error);
    }
    notifyListeners();
  }

  Future<void> togglePlayback() async {
    final track = _currentTrack;
    if (track == null || !_isAuthorized) return;
    _errorMessage = '';
    try {
      if (_isPlaying) {
        await _gateway.pause();
      } else {
        await _gateway.resume();
      }
      _isPlaying = !_isPlaying;
    } catch (error) {
      _errorMessage = _userFacingError(error);
    }
    notifyListeners();
  }

  Future<void> skipToNext() => _runPlaybackCommand(_gateway.skipToNext);

  Future<void> skipToPrevious() => _runPlaybackCommand(_gateway.skipToPrevious);

  Future<void> _runPlaybackCommand(Future<void> Function() command) async {
    if (!_isAuthorized || _currentTrack == null) return;
    _errorMessage = '';
    try {
      await command();
    } catch (error) {
      _errorMessage = _userFacingError(error);
    }
    notifyListeners();
  }

  String _userFacingError(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('cors') || message.contains('failed to fetch')) {
      return 'Apple Music сервер не отвечает браузеру. Проверьте CORS и развертывание функции в Supabase.';
    }
    if (message.contains('apple music setup failed (404)')) {
      return 'Функция Apple Music не развернута в Supabase. Следуйте шагам из README.';
    }
    if (message.contains('subscri') || message.contains('membership')) {
      return 'Для воспроизведения нужен активный Apple Music аккаунт.';
    }
    if (message.contains('unavailable') || message.contains('unsupported')) {
      return 'Apple Music пока недоступен на этой платформе.';
    }
    if (message.contains('503') || message.contains('not configured')) {
      return 'Apple Music ещё не настроен: добавьте ключ MusicKit в Supabase Edge Function.';
    }
    return 'Apple Music не ответил. Проверьте соединение и попробуйте снова.';
  }
}
