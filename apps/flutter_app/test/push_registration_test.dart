import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:readline/api.dart';
import 'package:readline/push_registration.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeMessagingGateway implements MessagingGateway {
  final tokens = StreamController<String>.broadcast();
  String? token = 'initial-token';
  bool permissionGranted = true;
  bool initialized = false;
  bool deleted = false;
  final autoInitValues = <bool>[];

  @override
  Future<void> initialize() async => initialized = true;

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<void> setAutoInitEnabled(bool enabled) async {
    autoInitValues.add(enabled);
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => tokens.stream;

  @override
  Future<void> deleteToken() async => deleted = true;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'registers the token and replaces the device on token refresh',
    () async {
      final messaging = FakeMessagingGateway();
      final requests = <String>[];
      var nextId = 10;
      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url.path} ${request.body}');
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'data': {'id': nextId++, 'push_token': 'token'},
              'error': null,
            }),
            201,
          );
        }
        return http.Response('{"data":{"deleted":true},"error":null}', 200);
      });
      final service = PushRegistrationService(
        api: Api(baseUrl: 'https://example.test', client: client),
        messaging: messaging,
        platform: 'android',
      );

      await service.setEnabled(true);
      messaging.tokens.add('refreshed-token');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(messaging.initialized, isTrue);
      expect(requests.first, contains('initial-token'));
      expect(requests, contains('DELETE /devices/10 '));
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getInt('push_device_id'), 11);
      await service.dispose();
      await messaging.tokens.close();
    },
  );

  test('unregisters the device and deletes the token when disabled', () async {
    final messaging = FakeMessagingGateway();
    final deletedPaths = <String>[];
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        return http.Response('{"data":{"id":20},"error":null}', 201);
      }
      deletedPaths.add(request.url.path);
      return http.Response('{"data":{"deleted":true},"error":null}', 200);
    });
    final service = PushRegistrationService(
      api: Api(baseUrl: 'https://example.test', client: client),
      messaging: messaging,
      platform: 'ios',
    );

    await service.setEnabled(true);
    await service.setEnabled(false);

    expect(deletedPaths, ['/devices/20']);
    expect(messaging.autoInitValues, [true, false]);
    expect(messaging.deleted, isTrue);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getInt('push_device_id'), isNull);
    await service.dispose();
    await messaging.tokens.close();
  });
}
