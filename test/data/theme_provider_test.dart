import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/data/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults to the dark palette used by the player UI', () async {
    final theme = ThemeProvider();

    expect(theme.themeMode, ThemeMode.dark);
    await theme.load();
    expect(theme.themeMode, ThemeMode.dark);
  });

  test('restores an explicitly selected theme mode', () async {
    SharedPreferences.setMockInitialValues({
      'themeMode': ThemeMode.light.index,
    });
    final theme = ThemeProvider();

    await theme.load();

    expect(theme.themeMode, ThemeMode.light);
  });

  test('persists theme and supported locales', () async {
    final theme = ThemeProvider();
    await theme.setTheme(ThemeMode.light);
    await theme.setLocale(const Locale('en'));
    expect(theme.themeMode, ThemeMode.light);
    expect(theme.locale, const Locale('en'));

    await theme.setLocale(const Locale('kk'));
    expect(theme.locale, const Locale('kk'));
  });

  test(
    'rejects unsupported locales without changing the current locale',
    () async {
      final theme = ThemeProvider();
      await expectLater(
        theme.setLocale(const Locale('fr')),
        throwsArgumentError,
      );
      expect(theme.locale, const Locale('ru'));
    },
  );
}
