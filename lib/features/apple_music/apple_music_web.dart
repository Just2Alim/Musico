import 'dart:js_interop';

import 'apple_music_gateway.dart';
import '../../data/supabase_config.dart';

AppleMusicGateway get appleMusicWebGateway => _AppleMusicWebGateway();

@JS('window.musicoConfigureAppleMusic')
external void _configureAppleMusic(String url, String key);

@JS('window.musicoAppleMusic')
external JSFunction get _webInvoke;

class _AppleMusicWebGateway implements AppleMusicGateway {
  Future<JSAny?> _call(String method, [List<Object?> args = const []]) async {
    if (method == 'authorize') {
      _configureAppleMusic(SupabaseConfig.url, SupabaseConfig.anonKey);
    }
    final promise =
        _webInvoke.callAsFunction(null, method.toJS, args.jsify())
            as JSPromise<JSAny?>;
    return promise.toDart;
  }

  @override
  Future<bool> authorize() async =>
      (await _call('authorize'))!.dartify() as bool;

  @override
  Future<List<AppleMusicTrack>> search(String query) async {
    final rows = (await _call('search', [query]))!.dartify() as List<dynamic>;
    return rows
        .whereType<Map<Object?, Object?>>()
        .map((row) => AppleMusicTrack.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<void> play(String songId) async {
    await _call('play', [songId]);
  }

  @override
  Future<void> pause() async {
    await _call('pause');
  }

  @override
  Future<void> resume() async {
    await _call('resume');
  }

  @override
  Future<void> skipToNext() async {
    await _call('next');
  }

  @override
  Future<void> skipToPrevious() async {
    await _call('previous');
  }
}
