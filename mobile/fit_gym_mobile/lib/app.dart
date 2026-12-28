import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'core/network/api_client.dart';
import 'core/network/token_store.dart';
import 'core/ui/fit_theme.dart';
import 'features/ai/ai_store.dart';
import 'features/auth/first_password_page.dart';
import 'features/auth/forgot_password_page.dart';
import 'features/auth/login_page.dart';
import 'features/home/member_home_page.dart';
import 'features/organization/organization_brand.dart';

class FitGymApp extends StatefulWidget {
  const FitGymApp({
    super.key,
    this.apiClient,
    this.aiStore = const DeviceAiStore(),
  });

  final ApiClient? apiClient;
  final AiLocalStore aiStore;

  @override
  State<FitGymApp> createState() => _FitGymAppState();
}

class _FitGymAppState extends State<FitGymApp> {
  late final ApiClient _apiClient =
      widget.apiClient ??
      ApiClient(tokenStore: kIsWeb ? null : const SecureTokenStore());
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _authenticated = false;
  bool _requirePasswordChange = false;
  bool _checkingSession = true;
  String? _signOutReason;
  OrganizationBrand _brand = OrganizationBrand.fallback;

  @override
  void initState() {
    super.initState();
    _apiClient.onSessionExpired = _signOut;
    _apiClient.onPasswordChangeRequired = _handlePasswordChangeRequired;
    _apiClient.onAccountLocked = (reason) => _signOut(reason: reason);
    _restoreSession();
    _loadBrand();
  }

  void _handlePasswordChangeRequired() {
    if (!mounted || _requirePasswordChange) return;
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() => _requirePasswordChange = true);
  }

  Future<void> _restoreSession() async {
    final restored = await _apiClient.restoreSession();
    if (mounted) {
      setState(() {
        _authenticated = restored;
        _checkingSession = false;
      });
    }
  }

  void _signOut({String? reason}) {
    _apiClient.logout();
    // The next member on this device must give camera consent again. No storage on web: nothing to clear.
    unawaited(widget.aiStore.clear().catchError((_) {}));
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    if (mounted) {
      setState(() {
        _authenticated = false;
        _requirePasswordChange = false;
        _signOutReason = reason;
      });
    }
  }

  Future<void> _loadBrand() async {
    try {
      final brand = await _apiClient.loadBrand();
      if (mounted) setState(() => _brand = brand);
    } catch (_) {
      // Branding is optional; a temporary outage must not block sign-in.
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: _brand.displayName,
      debugShowCheckedModeBanner: false,
      theme: buildFitTheme(),
      routes: {
        '/forgot-password': (_) => ForgotPasswordPage(apiClient: _apiClient),
      },
      home: _checkingSession
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _authenticated && _requirePasswordChange
          ? FirstPasswordPage(
              apiClient: _apiClient,
              onCompleted: _signOut,
              onLogout: _signOut,
            )
          : _authenticated
          ? MemberHomePage(apiClient: _apiClient, onLogout: _signOut)
          : LoginPage(
              organizationName: _brand.displayName,
              logoUrl: _brand.hasLogo
                  ? '${ApiClient.baseUrl}/api/organization/logo'
                  : null,
              apiClient: _apiClient,
              notice: _signOutReason,
              onLoggedIn: () => setState(() {
                _signOutReason = null;
                _authenticated = true;
                _requirePasswordChange = false;
              }),
            ),
    );
  }
}
