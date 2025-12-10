import 'package:flutter/material.dart';
import 'package:flmhaiti_fall25team/screens/auth/login_screen.dart';
import 'package:flmhaiti_fall25team/screens/dashboard/dashboard_screen.dart';
import 'package:flmhaiti_fall25team/auth/supabase_auth_manager.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final _authManager = SupabaseAuthManager();
  bool _isLoading = true;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _checkAuthState();
    _listenToAuthChanges();
  }

  void _checkAuthState() {
    final user = _authManager.currentUser;
    setState(() {
      _currentUser = user;
      _isLoading = false;
    });
  }

  void _listenToAuthChanges() {
    _authManager.authStateChanges.listen((AuthState state) {
      if (mounted) {
        setState(() {
          _currentUser = state.session?.user;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // If user is logged in, show dashboard; otherwise show login
    return _currentUser != null
        ? const DashboardScreen()
        : const LoginScreen();
  }
}

