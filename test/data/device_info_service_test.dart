import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musico_app/data/device_info_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.musico/device');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('reads battery percentage from the native platform channel', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'getBatteryLevel');
          return 72;
        });

    expect(await DeviceInfoService().batteryLevel(), 72);
  });

  test('returns null when the native channel is unavailable', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => throw PlatformException(code: 'unavailable'),
        );

    expect(await DeviceInfoService().batteryLevel(), isNull);
  });
}
