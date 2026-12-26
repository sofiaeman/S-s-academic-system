import 'package:shared_preferences/shared_preferences.dart';

/// Simple local authentication service for offline-first use.
///
/// Stores login state and user credentials in SharedPreferences so the
/// app works without a backend or cloud synchronization.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _keyIsLoggedIn = 'auth_is_logged_in';
  static const _keyUserName = 'auth_user_name';
  static const _keyUserEmail = 'auth_user_email';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Returns true if a user is currently logged in.
  Future<bool> isLoggedIn() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  /// Returns the logged-in user's name, or null if none.
  Future<String?> getCurrentUser() async {
    final prefs = await _prefs;
    return prefs.getString(_keyUserName);
  }

  /// Logs the user in with name and email. This MVP keeps auth simple and
  /// local; production should never store passwords in plain text.
  Future<void> login({required String name, required String email}) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyUserName, name.trim());
    await prefs.setString(_keyUserEmail, email.trim());
  }

  /// Creates a new account and logs the user in.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final prefs = await _prefs;
    final existing = prefs.getString(_keyUserEmail);
    if (existing != null && existing.isNotEmpty) {
      throw Exception('An account with this email already exists.');
    }
    await login(name: name, email: email);
  }

  /// Logs the user out and clears local auth data.
  Future<void> logout() async {
    final prefs = await _prefs;
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUserName);
    await prefs.remove(_keyUserEmail);
  }
}
