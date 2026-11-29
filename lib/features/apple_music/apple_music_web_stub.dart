import 'apple_music_gateway.dart';

AppleMusicGateway get appleMusicWebGateway => _UnsupportedAppleMusicGateway();

class _UnsupportedAppleMusicGateway implements AppleMusicGateway {
  Never _unsupported() =>
      throw UnsupportedError('Apple Music web is unavailable.');

  @override
  Future<bool> authorize() async => _unsupported();
  @override
  Future<List<AppleMusicTrack>> search(String query) async => _unsupported();
  @override
  Future<void> play(String songId) async => _unsupported();
  @override
  Future<void> pause() async => _unsupported();
  @override
  Future<void> resume() async => _unsupported();
  @override
  Future<void> skipToNext() async => _unsupported();
  @override
  Future<void> skipToPrevious() async => _unsupported();
}
