import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/domain/recommendations/music_recommender.dart';

Map<String, dynamic> _track(int id, String artist, String genre) => {
  'id': id,
  'name': 'Track $id',
  'artist': artist,
  'genre': genre,
};

void main() {
  const recommender = MusicRecommender();

  test('ranks tracks from favorite artists and genres with an explanation', () {
    final recommendations = recommender.recommend(
      candidates: [
        _track(1, 'New Artist', 'Pop'),
        _track(2, 'Favorite Artist', 'Jazz'),
        _track(3, 'Another Artist', 'Pop'),
      ],
      favorites: [_track(99, 'Favorite Artist', 'Pop')],
      recentlyPlayed: const [],
    );

    expect(recommendations.first.track['id'], 2);
    expect(recommendations.first.reason, contains('Favorite Artist'));
    expect(recommendations.last.reason, contains('Pop'));
  });

  test(
    'excludes saved favorites, penalizes recent tracks, and removes duplicates',
    () {
      final recommendations = recommender.recommend(
        candidates: [
          _track(1, 'Artist', 'Rock'),
          _track(2, 'Artist', 'Rock'),
          _track(2, 'Artist', 'Rock'),
          _track(4, 'Artist', 'Rock'),
          _track(3, 'Elsewhere', 'Jazz'),
        ],
        favorites: [_track(1, 'Artist', 'Rock')],
        recentlyPlayed: [_track(2, 'Artist', 'Rock')],
      );

      expect(recommendations.map((item) => item.track['id']), [4, 2, 3]);
    },
  );

  test('returns no results for an empty catalogue or nonpositive limit', () {
    expect(
      recommender.recommend(candidates: [], favorites: [], recentlyPlayed: []),
      isEmpty,
    );
    expect(
      recommender.recommend(
        candidates: [_track(1, 'Artist', 'Pop')],
        favorites: const [],
        recentlyPlayed: const [],
        limit: 0,
      ),
      isEmpty,
    );
  });
}
