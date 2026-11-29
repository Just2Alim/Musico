import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/data/crash_report_service.dart';

void main() {
  group('CrashReportService', () {
    test('does not send reports when the user is signed out', () async {
      var sends = 0;
      final reporter = CrashReportService(
        isAuthenticated: () => false,
        sendReport: (_) async => sends++,
      );

      await reporter.report(StateError('private text'));

      expect(sends, 0);
    });

    test('sends a minimized report for an authenticated user', () async {
      Map<String, Object?>? payload;
      final reporter = CrashReportService(
        isAuthenticated: () => true,
        sendReport: (value) async => payload = value,
      );

      await reporter.report(StateError('email=user@example.com'));

      expect(payload, containsPair('error_type', 'StateError'));
      expect(payload, containsPair('message', 'Unhandled application error'));
      expect(payload, isNot(contains('stack_trace')));
      expect(payload.toString(), isNot(contains('user@example.com')));
    });

    test('never propagates a reporting failure', () async {
      final reporter = CrashReportService(
        isAuthenticated: () => true,
        sendReport: (_) async => throw StateError('network failed'),
      );

      await expectLater(reporter.report(Exception('original')), completes);
    });
  });
}
