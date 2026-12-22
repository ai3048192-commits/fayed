import 'dart:async';
import 'dart:developer' as dev;

import 'package:supabase_flutter/supabase_flutter.dart';

/// User-facing failure categories. The UI maps each to a localized message;
/// raw exception text is never shown to the user, except [FailureKind.rejected]
/// whose message is a short Arabic validation text written by our own
/// database functions (never a stack trace or SQL detail).
enum FailureKind {
  network,
  permission,
  rateLimited,
  invalidCredentials,
  tooManyAttempts,
  emailInUse,
  emailNotConfirmed,
  otpInvalid,
  phoneInUse,
  notFound,
  rejected,
  generic,
}

class AppFailure implements Exception {
  const AppFailure(this.kind, [this.debugCode, this.serverMessage]);
  final FailureKind kind;

  /// Internal code for logs only (never displayed).
  final String? debugCode;

  /// Readable reason raised by a FAYED RPC (e.g. "الكمية غير صالحة").
  final String? serverMessage;

  @override
  String toString() => 'AppFailure($kind, $debugCode)';

  /// Converts any thrown object into an [AppFailure], logging the original
  /// without personal data (only the error type/code).
  static AppFailure from(Object error, [StackTrace? st]) {
    if (error is AppFailure) return error;
    String? code;
    String? message;
    var kind = FailureKind.generic;

    if (error is AuthException) {
      code = 'auth/${error.code ?? error.statusCode}';
      final c = error.code ?? '';
      kind = switch (c) {
        'invalid_credentials' || 'user_not_found' || 'validation_failed' => FailureKind.invalidCredentials,
        'over_request_rate_limit' || 'over_email_send_rate_limit' || 'over_sms_send_rate_limit' =>
          FailureKind.tooManyAttempts,
        'user_already_exists' || 'email_exists' => FailureKind.emailInUse,
        'email_not_confirmed' => FailureKind.emailNotConfirmed,
        'otp_expired' || 'otp_disabled' => FailureKind.otpInvalid,
        'phone_exists' => FailureKind.phoneInUse,
        _ => error.statusCode == '429' ? FailureKind.tooManyAttempts : FailureKind.generic,
      };
      if (error is AuthRetryableFetchException) kind = FailureKind.network;
    } else if (error is PostgrestException) {
      code = 'db/${error.code}';
      kind = switch (error.code) {
        '42501' => FailureKind.permission,
        '54000' => FailureKind.rateLimited,
        'P0002' => FailureKind.notFound,
        '22023' || '23514' => FailureKind.rejected,
        'PGRST301' || 'PGRST302' => FailureKind.permission,
        _ => FailureKind.generic,
      };
      // Our RPCs raise short Arabic sentences; show those instead of a
      // generic message so the user knows what to fix.
      if (RegExp(r'[؀-ۿ]').hasMatch(error.message) && error.message.length <= 160) {
        message = error.message;
        if (kind == FailureKind.generic) kind = FailureKind.rejected;
      }
    } else if (error is StorageException) {
      code = 'storage/${error.statusCode}';
      kind = switch (error.statusCode) {
        '401' || '403' => FailureKind.permission,
        '404' => FailureKind.notFound,
        '413' => FailureKind.rejected,
        '429' => FailureKind.rateLimited,
        _ => FailureKind.generic,
      };
    } else if (error is TimeoutException || _isNetworkError(error)) {
      kind = FailureKind.network;
    }
    dev.log('AppFailure ${code ?? error.runtimeType}', name: 'fayed', stackTrace: st);
    return AppFailure(kind, code, message);
  }
}

/// Socket / HTTP client failures, matched by type name so this file also
/// compiles for the web (no dart:io there).
bool _isNetworkError(Object e) {
  final t = e.runtimeType.toString();
  return t.contains('SocketException') || t.contains('ClientException') || t.contains('HandshakeException');
}
