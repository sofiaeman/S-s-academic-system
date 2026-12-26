import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/shell/app_shell.dart';
import 'services/auth_service.dart';
import 'services/theme_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SsAcademicApp());
}

/// Root widget for S's — Student Academic Management System.
class SsAcademicApp extends StatefulWidget {
  const SsAcademicApp({super.key});

  @override
  State<SsAcademicApp> createState() => _SsAcademicAppState();
}

class _SsAcademicAppState extends State<SsAcademicApp> {
  bool _isLoggedIn = false;
  bool _isCheckingAuth = true;
  AuthMode _authMode = AuthMode.login;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadStartupState();
  }

  Future<void> _loadStartupState() async {
    final results = await Future.wait<dynamic>([
      AuthService.instance.isLoggedIn(),
      ThemeService.instance.loadThemeMode(),
    ]);
    if (!mounted) return;
    setState(() {
      _isLoggedIn = results[0] as bool;
      _themeMode = results[1] as ThemeMode;
      _isCheckingAuth = false;
    });
  }

  void _onSignedIn() {
    setState(() {
      _isLoggedIn = true;
      _authMode = AuthMode.login;
    });
  }

  void _onSignedOut() {
    setState(() {
      _isLoggedIn = false;
      _authMode = AuthMode.login;
    });
  }

  void _showSignUp() {
    setState(() => _authMode = AuthMode.signup);
  }

  void _showLogin() {
    setState(() => _authMode = AuthMode.login);
  }

  Future<void> _onThemeModeChanged(ThemeMode mode) async {
    if (mode == _themeMode) return;
    setState(() => _themeMode = mode);
    await ThemeService.instance.saveThemeMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAuth) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _themeMode,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: _isLoggedIn
          ? AppShell(
              onSignedOut: _onSignedOut,
              themeMode: _themeMode,
              onThemeModeChanged: _onThemeModeChanged,
            )
          : _authMode == AuthMode.signup
          ? SignUpScreen(onSignIn: _showLogin)
          : LoginScreen(onSignedIn: _onSignedIn, onCreateAccount: _showSignUp),
    );
  }
}

/// Whether the app is showing the login or sign-up form.
enum AuthMode { login, signup }
