import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/features/auth/domain/signed_up_link.dart';
import 'package:schplitt/features/auth/presentation/sign_in_page.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

/// Counts sign-ins and cancels each, so the page stays.
class CountingAuthController extends AuthController {
  int signIns = 0;

  @override
  Future<void> signIn() async {
    signIns++;
    throw const SignInCancelledException();
  }
}

void main() {
  late CountingAuthController auth;

  Future<void> pumpPage(WidgetTester tester, {required bool signedUp}) async {
    auth = CountingAuthController();
    await tester.pumpApp(
      SignInPage(signedUp: signedUp),
      overrides: [
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(testServer),
        ),
        authControllerProvider.overrideWith(() => auth),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('waits for a tap', (tester) async {
    await pumpPage(tester, signedUp: false);

    expect(auth.signIns, 0);
    expect(find.textContaining('Konto ist bereit'), findsNothing);
  });

  testWidgets('after signing up in the browser, signs in at once', (
    tester,
  ) async {
    await pumpPage(tester, signedUp: true);

    expect(auth.signIns, 1);
    expect(find.textContaining('Konto ist bereit'), findsOneWidget);
  });

  test('knows the link back from the page after signing up', () {
    expect(isSignedUpLink(Uri.parse('schplitt://signed-up')), isTrue);
    expect(isSignedUpLink(Uri.parse('https://example.org/signed-up')), isTrue);
    expect(isSignedUpLink(Uri.parse('https://example.org/invite#x')), isFalse);
    expect(isSignedUpLink(Uri.parse('schplitt://invite?server=x')), isFalse);
    expect(
      isSignedUpLink(Uri.parse('de.schepel.schplitt://oauth?code=x')),
      isFalse,
    );
  });
}
