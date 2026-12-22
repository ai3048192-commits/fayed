import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_failure.dart';
import '../../core/notifications/push.dart';

/// Email/password accounts (Supabase Auth) with a mandatory, OTP-verified
/// phone number on the same account. The database only accepts requests and
/// donations from accounts whose phone is confirmed (`auth.users.phone_confirmed_at`).
class AuthRepository {
  AuthRepository(this._auth);
  final GoTrueClient _auth;

  /// Emits the current user right away, then on every sign-in, sign-out,
  /// token refresh and user update (e.g. after the phone is verified).
  Stream<User?> authChanges() => _auth.onAuthStateChange.map((s) => s.session?.user);
  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) =>
      _guard(() => _auth.signInWithPassword(email: email.trim(), password: password));

  /// Returns true when the project requires email confirmation: the account
  /// exists but there is no session until the user opens the email link.
  Future<bool> register(String email, String password, {String locale = 'ar'}) => _guard(() async {
        final r = await _auth.signUp(email: email.trim(), password: password, data: {'locale': locale});
        return r.session == null;
      });

  /// Always reports success to the UI, so the response never reveals whether
  /// an account exists for that email.
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      if (e.statusCode == '429') throw AppFailure.from(e);
    }
  }

  Future<void> signOut() async {
    await Push.instance.unregister(); // stop this phone receiving the old account's alerts
    await _auth.signOut();
  }

  // --------------------------------------------- sign in by phone (no password)
  /// Texts a one-time code to [e164]. With [allowSignup] a new number gets a
  /// new account (it then picks its role in onboarding, like any new user).
  Future<void> sendLoginOtp(String e164, {bool allowSignup = true}) =>
      _guard(() => _auth.signInWithOtp(phone: e164, shouldCreateUser: allowSignup));

  /// Signs in with the code; the phone counts as verified right away.
  Future<void> verifyLoginOtp(String e164, String code) =>
      _guard(() => _auth.verifyOTP(type: OtpType.sms, phone: e164, token: code.trim()));

  // ----------------------------------------------------------- phone (OTP)
  String? _pendingPhone;

  /// Sends an SMS code to [e164] for the signed-in account. Needs an SMS
  /// provider (e.g. Twilio) enabled under Authentication → Providers → Phone.
  Future<String> sendOtp(String e164) async {
    if (_auth.currentUser == null) throw const AppFailure(FailureKind.permission);
    await _guard(() => _auth.updateUser(UserAttributes(phone: e164)));
    _pendingPhone = e164;
    return '';
  }

  Future<void> confirmOtp(String verificationId, String code) async {
    final phone = _pendingPhone;
    if (phone == null) throw const AppFailure(FailureKind.otpInvalid);
    await _guard(() => _auth.verifyOTP(type: OtpType.phoneChange, phone: phone, token: code.trim()));
    _pendingPhone = null;
    // Refresh so the new phone reaches every listener right away.
    await _guard(() => _auth.refreshSession());
  }

  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e, st) {
      throw AppFailure.from(e, st);
    }
  }
}

/// The verified phone of [u] in E.164 form, or null.
String? verifiedPhoneOf(User? u) {
  final p = u?.phone;
  if (p == null || p.isEmpty || u?.phoneConfirmedAt == null) return null;
  return p.startsWith('+') ? p : '+$p';
}
