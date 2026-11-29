abstract interface class AppleMusicGateway {
  Future<bool> authorize();
  Future<List<AppleMusicTrack>> search(String query);
  Future<void> play(String songId);
  Future<void> pause();
  Future<void> resume();
  Future<void> skipToNext();
  Future<void> skipToPrevious();
}

class AppleMusicTrack {
  const AppleMusicTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.artworkUrl,
    required this.durationMillis,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String artworkUrl;
  final int durationMillis;

  factory AppleMusicTrack.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final artist = json['artist'];
    final album = json['album'];
    final artworkUrl = json['artworkUrl'];
    if (id is! String ||
        id.isEmpty ||
        title is! String ||
        title.trim().isEmpty ||
        artist is! String ||
        artist.trim().isEmpty ||
        album is! String ||
        artworkUrl is! String ||
        Uri.tryParse(artworkUrl)?.scheme != 'https') {
      throw const FormatException('Apple Music returned an invalid song.');
    }
    final duration = json['durationMillis'];
    return AppleMusicTrack(
      id: id,
      title: title.trim(),
      artist: artist.trim(),
      album: album,
      artworkUrl: artworkUrl,
      durationMillis: duration is num ? duration.toInt() : 0,
    );
  }
}
