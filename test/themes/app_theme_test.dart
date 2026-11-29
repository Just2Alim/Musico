import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/themes/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('uses Musico coral instead of a streaming-green brand accent', () {
      expect(AppTheme.accent, const Color(0xFFFF7359));
      expect(AppTheme.canvas, const Color(0xFF171522));
    });

    test('dark pages share Musico background, accent, and card surface', () {
      final theme = AppTheme.forBrightness(Brightness.dark);

      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, AppTheme.canvas);
      expect(theme.colorScheme.primary, AppTheme.accent);
      expect(theme.cardTheme.color, AppTheme.surface);
    });

    test('navigation and form fields use shared surfaces', () {
      final theme = AppTheme.forBrightness(Brightness.dark);

      expect(theme.navigationBarTheme.backgroundColor, AppTheme.surface);
      expect(theme.inputDecorationTheme.filled, isTrue);
      expect(theme.inputDecorationTheme.fillColor, AppTheme.surface);
    });

    test('headings keep foreground contrast in light and dark themes', () {
      final dark = AppTheme.forBrightness(Brightness.dark);
      final light = AppTheme.forBrightness(Brightness.light);

      expect(dark.textTheme.titleLarge?.color, const Color(0xFFF8F2ED));
      expect(light.textTheme.titleLarge?.color, const Color(0xFF272332));
      expect(dark.textTheme.bodyMedium?.color, AppTheme.mutedText);
      expect(light.textTheme.bodyMedium?.color, const Color(0xFF706A78));
    });
  });
}
