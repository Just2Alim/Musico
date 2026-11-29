import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/features/apple_music/apple_music_web_stub.dart';

void main() {
  test('unsupported platforms receive explicit Apple Music errors', () async {
    final gateway = appleMusicWebGateway;
    final unsupported = throwsA(isA<UnsupportedError>());

    await expectLater(gateway.authorize(), unsupported);
    await expectLater(gateway.search('test'), unsupported);
    await expectLater(gateway.play('song-id'), unsupported);
    await expectLater(gateway.pause(), unsupported);
    await expectLater(gateway.resume(), unsupported);
    await expectLater(gateway.skipToNext(), unsupported);
    await expectLater(gateway.skipToPrevious(), unsupported);
  });
}
