import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/features/apple_music/apple_music_controller.dart';
import 'package:musico_app/features/apple_music/apple_music_gateway.dart';
import 'package:musico_app/features/apple_music/apple_music_platform_gateway.dart';

const _song = AppleMusicTrack(
  id: '123',
  title: 'Fresh Signal',
  artist: 'North Star',
  album: 'New World',
  artworkUrl: 'https://is1-ssl.mzstatic.com/image.jpg',
  durationMillis: 210000,
);

class _FakeAppleMusicGateway implements AppleMusicGateway {
  bool authorizeResult = true;
  bool playing = false;
  String? failure;
  List<String> calls = [];

  @override
  Future<bool> authorize() async {
    calls.add('authorize');
    if (failure != null) throw StateError(failure!);
    return authorizeResult;
  }

  @override
  Future<List<AppleMusicTrack>> search(String query) async {
    calls.add('search:$query');
    if (failure != null) throw StateError(failure!);
    return [_song];
  }

  @override
  Future<void> play(String songId) async {
    calls.add('play:$songId');
    if (failure != null) throw StateError(failure!);
    playing = true;
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    if (failure != null) throw StateError(failure!);
    playing = false;
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
    if (failure != null) throw StateError(failure!);
    playing = true;
  }

  @override
  Future<void> skipToNext() async => calls.add('next');

  @override
  Future<void> skipToPrevious() async => calls.add('previous');
}

class _DelayedAppleMusicGateway extends _FakeAppleMusicGateway {
  final pending = <String, Completer<List<AppleMusicTrack>>>{};

  @override
  Future<List<AppleMusicTrack>> search(String query) {
    calls.add('search:$query');
    return (pending[query] = Completer<List<AppleMusicTrack>>()).future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'platform gateway delegates Apple operations through the iOS bridge',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('test.musico/apple_music');
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'authorize') return true;
        if (call.method == 'search') {
          return [
            {
              'id': '123',
              'title': 'Fresh Signal',
              'artist': 'North Star',
              'album': 'New World',
              'artworkUrl': 'https://is1-ssl.mzstatic.com/image.jpg',
              'durationMillis': 210000,
            },
          ];
        }
        return null;
      });
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final gateway = AppleMusicPlatformGateway(channel: channel);

      expect(await gateway.authorize(), isTrue);
      expect((await gateway.search('fresh')).single.id, '123');
      await gateway.play('123');
      await gateway.pause();
      await gateway.resume();
      await gateway.skipToPrevious();
      await gateway.skipToNext();

      expect(calls, [
        'authorize',
        'search',
        'play',
        'pause',
        'resume',
        'previous',
        'next',
      ]);
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
    },
  );

  test('track parser rejects unsafe or incomplete Apple catalog rows', () {
    expect(
      () => AppleMusicTrack.fromJson({
        'id': '1',
        'title': 'Song',
        'artist': 'Artist',
        'album': 'Album',
        'artworkUrl': 'http://example.com/artwork.jpg',
      }),
      throwsFormatException,
    );
  });

  test('connect requests Apple authorization and exposes its result', () async {
    final gateway = _FakeAppleMusicGateway();
    final controller = AppleMusicController(gateway);

    final connected = await controller.connect();

    expect(connected, isTrue);
    expect(controller.isAuthorized, isTrue);
    expect(gateway.calls, ['authorize']);
  });

  test('cancelled authorization keeps account disconnected', () async {
    final gateway = _FakeAppleMusicGateway()..authorizeResult = false;
    final controller = AppleMusicController(gateway);

    expect(await controller.connect(), isFalse);
    expect(controller.isAuthorized, isFalse);
    expect(controller.errorMessage, contains('разрешение'));
  });

  test('search requires authorization and trims the query', () async {
    final gateway = _FakeAppleMusicGateway();
    final controller = AppleMusicController(gateway);

    await controller.search('  fresh signal  ');
    expect(controller.errorMessage, contains('подключите Apple Music'));
    expect(gateway.calls, isEmpty);

    await controller.connect();
    await controller.search('  fresh signal  ');
    expect(controller.results.single, _song);
    expect(gateway.calls, contains('search:fresh signal'));
  });

  test('a late Apple Music search cannot replace newer results', () async {
    final gateway = _DelayedAppleMusicGateway();
    final controller = AppleMusicController(gateway);
    await controller.connect();

    final olderSearch = controller.search('older');
    final newerSearch = controller.search('newer');
    gateway.pending['newer']!.complete([_song]);
    await newerSearch;
    gateway.pending['older']!.complete([
      const AppleMusicTrack(
        id: 'old',
        title: 'Old result',
        artist: 'Old artist',
        album: 'Old album',
        artworkUrl: 'https://is1-ssl.mzstatic.com/image.jpg',
        durationMillis: 1000,
      ),
    ]);
    await olderSearch;

    expect(controller.query, 'newer');
    expect(controller.results, [_song]);
    expect(controller.isSearching, isFalse);
  });

  test('playback commands go only through MusicKit gateway', () async {
    final gateway = _FakeAppleMusicGateway();
    final controller = AppleMusicController(gateway);
    await controller.connect();
    await controller.play(_song);
    expect(controller.currentTrack, _song);
    expect(controller.isPlaying, isTrue);

    await controller.togglePlayback();
    expect(controller.isPlaying, isFalse);
    await controller.togglePlayback();
    await controller.skipToNext();

    expect(gateway.calls, containsAll(['play:123', 'pause', 'resume', 'next']));
  });

  test('gateway errors become recoverable user feedback', () async {
    final gateway = _FakeAppleMusicGateway()..failure = 'not subscribed';
    final controller = AppleMusicController(gateway);

    await controller.connect();
    expect(controller.isAuthorized, isFalse);
    expect(controller.errorMessage, isNotEmpty);
    gateway.failure = null;
    expect(await controller.connect(), isTrue);
    await controller.play(_song);
    gateway.failure = 'playback unavailable';
    await controller.togglePlayback();
    expect(controller.errorMessage, isNotEmpty);
  });
}
