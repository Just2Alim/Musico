import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/features/apple_music/apple_music_controller.dart';
import 'package:musico_app/features/apple_music/apple_music_gateway.dart';
import 'package:musico_app/features/apple_music/apple_music_screen.dart';

const _song = AppleMusicTrack(
  id: '123',
  title: 'Fresh Signal',
  artist: 'North Star',
  album: 'New World',
  artworkUrl: 'https://is1-ssl.mzstatic.com/image.jpg',
  durationMillis: 210000,
);

class _FakeGateway implements AppleMusicGateway {
  final calls = <String>[];

  @override
  Future<bool> authorize() async {
    calls.add('authorize');
    return true;
  }

  @override
  Future<List<AppleMusicTrack>> search(String query) async {
    calls.add('search:$query');
    return [_song];
  }

  @override
  Future<void> play(String songId) async => calls.add('play:$songId');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> skipToNext() async => calls.add('next');

  @override
  Future<void> skipToPrevious() async => calls.add('previous');
}

void main() {
  testWidgets('connects, searches and plays an Apple Music catalog result', (
    tester,
  ) async {
    final gateway = _FakeGateway();
    final controller = AppleMusicController(gateway);
    await tester.pumpWidget(
      MaterialApp(home: AppleMusicScreen(controller: controller)),
    );

    expect(find.text('Apple Music'), findsWidgets);
    await tester.ensureVisible(find.text('Подключить Apple Music'));
    await tester.ensureVisible(find.text('Подключить Apple Music'));
    await tester.tap(find.text('Подключить Apple Music'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('apple-music-search')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('apple-music-search')),
      'fresh',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Fresh Signal'), findsOneWidget);

    await tester.tap(find.byTooltip('Воспроизвести Fresh Signal'));
    await tester.pumpAndSettle();
    expect(controller.currentTrack?.id, '123');
    expect(find.text('Fresh Signal'), findsWidgets);
    expect(
      gateway.calls,
      containsAll(['authorize', 'search:fresh', 'play:123']),
    );
  });

  testWidgets(
    'shows guidance and retains local library fallback after cancellation',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      final gateway = _CancelledGateway();
      final controller = AppleMusicController(gateway);
      await tester.pumpWidget(
        MaterialApp(home: AppleMusicScreen(controller: controller)),
      );

      await tester.tap(find.text('Подключить Apple Music'));
      await tester.pumpAndSettle();

      expect(find.textContaining('отменил разрешение'), findsOneWidget);
      expect(
        find.textContaining('Продолжить с каталогом Musico'),
        findsOneWidget,
      );
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );
}

class _CancelledGateway extends _FakeGateway {
  @override
  Future<bool> authorize() async => false;
}
