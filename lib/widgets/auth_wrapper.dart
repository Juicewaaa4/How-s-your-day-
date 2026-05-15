import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/cloud_sync_service.dart';
import '../screens/dashboard_screen.dart';
import '../screens/login_screen.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  String? _lastSyncedUid;
  bool _isSyncing = false;

  /// Called once when a new user session is detected.
  /// Pulls their cloud data into Hive so everything is ready.
  Future<void> _onLogin(User user) async {
    if (_lastSyncedUid == user.uid || _isSyncing) return;
    _isSyncing = true;
    _lastSyncedUid = user.uid;

    await CloudSyncService.instance.pullAllEntries();

    _isSyncing = false;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.instance.authStateChanges,
      builder: (context, snapshot) {
        // Waiting for the initial Firebase auth state check
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D0D0D),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF7B61FF)),
            ),
          );
        }

        final user = snapshot.data;

        // ── Authenticated → Dashboard ────────────────────────────────────
        if (user != null) {
          _onLogin(user); // background cloud pull
          return const DashboardScreen();
        }

        // ── Not authenticated → Login ────────────────────────────────────
        _lastSyncedUid = null; // reset for next login
        return const LoginScreen();
      },
    );
  }
}
