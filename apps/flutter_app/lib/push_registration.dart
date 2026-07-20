import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'firebase_options.dart';

abstract interface class PushRegistration {
  Future<void> setEnabled(bool enabled);
  Future<void> dispose();
}

abstract interface class MessagingGateway {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<void> setAutoInitEnabled(bool enabled);
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Future<void> deleteToken();
}

class FirebaseMessagingGateway implements MessagingGateway {
  @override
  Future<void> initialize() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  }

  @override
  Future<bool> requestPermission() async {
    final settings = await FirebaseMessaging.instance.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<void> setAutoInitEnabled(bool enabled) =>
      FirebaseMessaging.instance.setAutoInitEnabled(enabled);

  @override
  Future<String?> getToken() async {
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      final apnsToken = await FirebaseMessaging.instance.getAPNSToken();
      if (apnsToken == null) return null;
    }
    return FirebaseMessaging.instance.getToken();
  }

  @override
  Stream<String> get onTokenRefresh =>
      FirebaseMessaging.instance.onTokenRefresh;

  @override
  Future<void> deleteToken() => FirebaseMessaging.instance.deleteToken();
}

class PushRegistrationService implements PushRegistration {
  PushRegistrationService({
    required this.api,
    MessagingGateway? messaging,
    String? platform,
  }) : messaging = messaging ?? FirebaseMessagingGateway(),
       platform = platform ?? _currentPlatform();

  static const _deviceIdKey = 'push_device_id';

  final Api api;
  final MessagingGateway messaging;
  final String platform;
  StreamSubscription<String>? _tokenSubscription;
  bool _initialized = false;

  @override
  Future<void> setEnabled(bool enabled) async {
    if (!enabled) {
      await _disable();
      return;
    }
    try {
      await messaging.initialize();
      _initialized = true;
      debugPrint('Push registration: Firebase initialized');
      await messaging.setAutoInitEnabled(true);
      if (!await messaging.requestPermission()) {
        debugPrint('Push registration: notification permission denied');
        return;
      }
      final token = await messaging.getToken();
      if (token == null) {
        debugPrint('Push registration: FCM token is not available yet');
      } else {
        debugPrint(
          'Push registration: FCM token obtained (${token.length} chars)',
        );
        await _registerToken(token);
      }
      await _tokenSubscription?.cancel();
      _tokenSubscription = messaging.onTokenRefresh.listen(
        (token) => _registerToken(token),
        onError: (_) {},
      );
    } catch (error) {
      // Firebase configuration is optional during local development.
      debugPrint('Push registration: initialization failed: $error');
    }
  }

  Future<void> _registerToken(String token) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final previousId = preferences.getInt(_deviceIdKey);
      final device = await api.request<Map<String, dynamic>>(
        'POST',
        '/devices',
        body: {'platform': platform, 'push_token': token},
      );
      final deviceId = device['id'] as int;
      await preferences.setInt(_deviceIdKey, deviceId);
      debugPrint('Push registration: Worker device $deviceId registered');
      if (previousId != null && previousId != deviceId) {
        try {
          await api.request<Map<String, dynamic>>(
            'DELETE',
            '/devices/$previousId',
          );
        } catch (_) {}
      }
    } catch (error) {
      debugPrint('Push registration: Worker registration failed: $error');
    }
  }

  Future<void> _disable() async {
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
    final preferences = await SharedPreferences.getInstance();
    final deviceId = preferences.getInt(_deviceIdKey);
    if (deviceId != null) {
      try {
        await api.request<Map<String, dynamic>>('DELETE', '/devices/$deviceId');
        await preferences.remove(_deviceIdKey);
      } catch (_) {}
    }
    if (_initialized) {
      try {
        await messaging.setAutoInitEnabled(false);
        await messaging.deleteToken();
      } catch (_) {}
    }
  }

  @override
  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
  }

  static String _currentPlatform() => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.macOS => 'macos',
    _ => 'android',
  };
}
