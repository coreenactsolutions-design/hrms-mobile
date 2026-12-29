import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Everything needed to restore a signed-in session between app launches.
class StoredSession {
  const StoredSession({
    required this.token,
    required this.user,
    required this.tenantSlug,
    required this.baseUrl,
  });

  final String token;
  final AppUser user;
  final String tenantSlug;
  final String baseUrl;
}

/// Persists the auth token, user and tenant slug with shared_preferences.
///
/// The web app keeps the token in sessionStorage/localStorage; the mobile
/// equivalent is app-private storage. Swap this class for flutter_secure_storage
/// later if you want the token in the iOS keychain.
class SessionStore {
  static const _kToken = 'hrms_token';
  static const _kUser = 'hrms_user';
  static const _kTenant = 'hrms_tenant_slug';
  static const _kBaseUrl = 'hrms_base_url';

  Future<StoredSession?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kToken);
    if (token == null || token.trim().isEmpty) return null;
    final userJson = prefs.getString(_kUser);
    if (userJson == null) return null;
    try {
      final decoded = jsonDecode(userJson);
      if (decoded is! Map) return null;
      return StoredSession(
        token: token,
        user: AppUser.fromJson(decoded.cast<String, dynamic>()),
        tenantSlug: prefs.getString(_kTenant) ?? '',
        baseUrl: prefs.getString(_kBaseUrl) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write({
    required String token,
    required AppUser user,
    required String tenantSlug,
    required String baseUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUser, jsonEncode(user.toJson()));
    await prefs.setString(_kTenant, tenantSlug);
    await prefs.setString(_kBaseUrl, baseUrl);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
    await prefs.remove(_kTenant);
  }
}
