class MusicRecommendation {
  const MusicRecommendation({required this.track, required this.reason});

  final Map<String, dynamic> track;
  final String reason;
}

/// Ranks only tracks already available in Musico's licensed catalogue.
class MusicRecommender {
  const MusicRecommender();

  List<MusicRecommendation> recommend({
    required List<Map<String, dynamic>> candidates,
    required List<Map<String, dynamic>> favorites,
    required List<Map<String, dynamic>> recentlyPlayed,
    int limit = 12,
  }) {
    if (limit <= 0 || candidates.isEmpty) return const [];
    final favoriteIds = _ids(favorites);
    final recentIds = _ids(recentlyPlayed);
    final favoriteArtists = _weights(favorites, 'artist', 4);
    final favoriteGenres = _weights(favorites, 'genre', 3);
    final recentArtists = _weights(recentlyPlayed, 'artist', 2);
    final recentGenres = _weights(recentlyPlayed, 'genre', 1);
    final seen = <String>{};
    final ranked =
        <({Map<String, dynamic> track, int score, int order, String reason})>[];

    for (var index = 0; index < candidates.length; index++) {
      final track = candidates[index];
      final id = _id(track['id']);
      if (id == null || favoriteIds.contains(id) || !seen.add(id)) continue;

      final artist = _key(track['artist']);
      final genre = _key(track['genre']);
      final artistScore =
          (favoriteArtists[artist] ?? 0) + (recentArtists[artist] ?? 0);
      final genreScore =
          (favoriteGenres[genre] ?? 0) + (recentGenres[genre] ?? 0);
      final score = artistScore + genreScore - (recentIds.contains(id) ? 5 : 0);
      final reason = artistScore >= genreScore && artistScore > 0
          ? 'Потому что тебе нравится ${track['artist']}'
          : genreScore > 0
          ? 'В жанре ${track['genre']}, который ты слушаешь'
          : 'Открой для себя новый трек';
      ranked.add((
        track: Map.unmodifiable(track),
        score: score,
        order: index,
        reason: reason,
      ));
    }

    ranked.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore == 0 ? a.order.compareTo(b.order) : byScore;
    });
    return ranked
        .take(limit)
        .map(
          (item) => MusicRecommendation(track: item.track, reason: item.reason),
        )
        .toList(growable: false);
  }

  Set<String> _ids(List<Map<String, dynamic>> tracks) =>
      tracks.map((track) => _id(track['id'])).whereType<String>().toSet();

  Map<String, int> _weights(
    List<Map<String, dynamic>> tracks,
    String field,
    int weight,
  ) {
    final counts = <String, int>{};
    for (final track in tracks) {
      final key = _key(track[field]);
      if (key.isNotEmpty) {
        counts.update(key, (value) => value + weight, ifAbsent: () => weight);
      }
    }
    return counts;
  }

  String? _id(Object? value) => value?.toString();
  String _key(Object? value) =>
      value is String ? value.trim().toLowerCase() : '';
}
