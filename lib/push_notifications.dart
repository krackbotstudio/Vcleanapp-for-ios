import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'account_data.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class PushNotifications {
  static const _channel = MethodChannel('com.vcleanlaundry/notifications');

  static bool _initialized = false;
  static String? _currentToken;
  static StreamSubscription<String>? _tokenSub;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init() async {
    if (_initialized || !_supported) return;
    _initialized = true;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await FirebaseMessaging.instance
            .setForegroundNotificationPresentationOptions(
              alert: true,
              badge: true,
              sound: true,
            );
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        await _channel.invokeMethod<void>('initChannel');
      }

      _currentToken = await FirebaseMessaging.instance.getToken();

      FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        if (notification == null) return;
        if (defaultTargetPlatform == TargetPlatform.android) {
          unawaited(
            _channel.invokeMethod<void>('show', {
              'id': notification.hashCode,
              'title': notification.title ?? 'Vclean Laundry',
              'body': notification.body ?? '',
            }),
          );
        }
      });
    } catch (_) {
      // Ignore Firebase initialization errors on unsupported/test environments.
    }
  }

  static String get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  static void bindSession(AccountApi accounts, String authToken) {
    if (!_supported) return;
    if (_currentToken != null) {
      unawaited(
        accounts.registerPushToken(
          authToken,
          _currentToken!,
          platform: _platform,
        ),
      );
    } else {
      unawaited(
        FirebaseMessaging.instance.getToken().then((token) {
          if (token != null && token.isNotEmpty) {
            _currentToken = token;
            return accounts.registerPushToken(
              authToken,
              token,
              platform: _platform,
            );
          }
          return Future<void>.value();
        }).catchError((_) {}),
      );
    }
    _tokenSub?.cancel();
    _tokenSub = FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      _currentToken = newToken;
      unawaited(
        accounts.registerPushToken(authToken, newToken, platform: _platform),
      );
    });
  }

  static void clearSession() {
    _tokenSub?.cancel();
    _tokenSub = null;
  }
}
