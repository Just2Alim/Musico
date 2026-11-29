import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/data/theme_provider.dart';
import 'package:musico_app/features/player/playback_cubit.dart';
import 'package:musico_app/providers/audio_player_provider.dart';
import 'package:musico_app/screens/account_screen.dart';
import 'package:provider/provider.dart';

class _Playback extends Cubit<PlaybackState> implements PlaybackCubit {
  _Playback()
    : super(
        const PlaybackState(
          currentTrack: null,
          isPlaying: false,
          isLoading: false,
          position: Duration.zero,
          duration: Duration.zero,
          errorMessage: '',
          repeatEnabled: false,
          shuffleEnabled: false,
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PlayerSettings extends ChangeNotifier
    implements AudioPlayerAlternativeProvider {
  bool autoPlayNextEnabled = true;
  bool shakeToSkipEnabled = false;

  @override
  Future<void> setAutoPlayNextEnabled(bool enabled) async {
    autoPlayNextEnabled = enabled;
    notifyListeners();
  }

  @override
  Future<void> setShakeToSkipEnabled(
    bool enabled, {
    bool persist = true,
  }) async {
    shakeToSkipEnabled = enabled;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _mountAccount(WidgetTester tester) async {
  final playback = _Playback();
  final player = _PlayerSettings();
  addTearDown(playback.close);
  addTearDown(player.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<ThemeProvider>(
      create: (_) => ThemeProvider(),
      child: ChangeNotifierProvider<AudioPlayerAlternativeProvider>.value(
        value: player,
        child: BlocProvider<PlaybackCubit>.value(
          value: playback,
          child: const MaterialApp(home: AccountScreen()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('account statistics avoid invented listening data', (
    tester,
  ) async {
    await _mountAccount(tester);
    await tester.tap(find.text('Статистика'));
    await tester.pumpAndSettle();

    expect(find.text('Топ исполнителей'), findsOneWidget);
    expect(find.textContaining('История пока пуста'), findsOneWidget);
    expect(find.text('The Weeknd'), findsNothing);
    expect(find.text('Открытие недели'), findsNothing);
    expect(find.text('Premium'), findsNothing);
  });

  testWidgets('settings expose working playback options, not inert controls', (
    tester,
  ) async {
    await _mountAccount(tester);
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();

    expect(find.text('Автоматически включать следующий трек'), findsOneWidget);
    expect(find.text('Резервное копирование данных'), findsNothing);
    expect(find.text('Загружать через мобильную сеть'), findsNothing);
    expect(find.text('Показывать эксплицитный контент'), findsNothing);
  });
}
