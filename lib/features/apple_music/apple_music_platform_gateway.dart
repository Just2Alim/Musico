import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'apple_music_gateway.dart';
import 'apple_music_web_stub.dart'
    if (dart.library.js_interop) 'apple_music_web.dart'
    as web;

const _appleMusicChannel = 'app.musico/apple_music';

class AppleMusicPlatformGateway implements AppleMusicGateway {
  AppleMusicPlatformGateway({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_appleMusicChannel);

  final MethodChannel _channel;

  void _requireSupportedPlatform() {
    if (!kIsWeb && defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnsupportedError(
        'Apple Music account playback is currently available in the iOS app.',
      );
    }
  }

  @override
  Future<bool> authorize() async {
    if (kIsWeb) return web.appleMusicWebGateway.authorize();
    _requireSupportedPlatform();
    return await _channel.invokeMethod<bool>('authorize') ?? false;
  }

  @override
  Future<List<AppleMusicTrack>> search(String query) async {
    if (kIsWeb) {
      return web.appleMusicWebGateway.search(query);
    }
    _requireSupportedPlatform();
    final rows =
        await _channel.invokeListMethod<Object?>('search', query) ?? [];
    return rows
        .whereType<Map<Object?, Object?>>()
        .map((row) => AppleMusicTrack.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<void> play(String songId) async {
    if (kIsWeb) return web.appleMusicWebGateway.play(songId);
    _requireSupportedPlatform();
    await _channel.invokeMethod<void>('play', songId);
  }

  @override
  Future<void> pause() async {
    if (kIsWeb) return web.appleMusicWebGateway.pause();
    _requireSupportedPlatform();
    await _channel.invokeMethod<void>('pause');
  }

  @override
  Future<void> resume() async {
    if (kIsWeb) return web.appleMusicWebGateway.resume();
    _requireSupportedPlatform();
    await _channel.invokeMethod<void>('resume');
  }

  @override
  Future<void> skipToNext() async {
    if (kIsWeb) return web.appleMusicWebGateway.skipToNext();
    _requireSupportedPlatform();
    await _channel.invokeMethod<void>('next');
  }

  @override
  Future<void> skipToPrevious() async {
    if (kIsWeb) return web.appleMusicWebGateway.skipToPrevious();
    _requireSupportedPlatform();
    await _channel.invokeMethod<void>('previous');
  }
}

AppleMusicGateway get appleMusicWebGateway => web.appleMusicWebGateway;
