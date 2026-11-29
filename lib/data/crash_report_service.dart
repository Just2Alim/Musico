import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CrashReportService {
  CrashReportService({
    bool Function()? isAuthenticated,
    Future<void> Function(Map<String, Object?> payload)? sendReport,
  }) : _isAuthenticated = isAuthenticated ?? _hasAuthenticatedUser,
       _sendReport = sendReport ?? _sendToSupabase;

  final bool Function() _isAuthenticated;
  final Future<void> Function(Map<String, Object?> payload) _sendReport;

  static bool _hasAuthenticatedUser() =>
      Supabase.instance.client.auth.currentUser != null;

  static Future<void> _sendToSupabase(Map<String, Object?> payload) async {
    await Supabase.instance.client.functions.invoke(
      'report-crash',
      body: payload,
    );
  }

  Future<void> report(Object error) async {
    if (!_isAuthenticated()) return;
    try {
      final errorType = error.runtimeType.toString();
      await _sendReport({
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase(),
        'error_type': errorType.substring(0, errorType.length.clamp(1, 160)),
        'message': 'Unhandled application error',
      });
    } catch (_) {
      // Reporting must never mask the original application error.
    }
  }
}
