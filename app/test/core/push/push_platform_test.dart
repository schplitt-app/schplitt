import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/push/push_platform.dart';

void main() {
  test('tokenOf reads an FCM token', () {
    expect(tokenOf({'token': 'fcm-1'}), const PushToken('fcm-1'));
  });

  test('tokenOf reads a UnifiedPush endpoint with its keys', () {
    expect(
      tokenOf({
        'token': 'https://ntfy.example/up1',
        'p256dh': 'BKey',
        'auth': 'secret',
      }),
      const PushToken(
        'https://ntfy.example/up1',
        webPushKeys: WebPushKeys(p256dh: 'BKey', auth: 'secret'),
      ),
    );
  });

  test('tokenOf ignores what is no token', () {
    expect(tokenOf(null), isNull);
    expect(tokenOf('fcm-1'), isNull);
    expect(tokenOf({'p256dh': 'BKey'}), isNull);
  });
}
