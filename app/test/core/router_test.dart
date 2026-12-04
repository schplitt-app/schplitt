import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/router.dart';

void main() {
  test('without a server, everything leads to the setup', () {
    for (final location in [Routes.groups, Routes.signIn, Routes.account]) {
      expect(
        redirectFor(location: location, hasServer: false, signedIn: false),
        Routes.setup,
      );
    }
    expect(
      redirectFor(location: Routes.setup, hasServer: false, signedIn: false),
      isNull,
    );
  });

  test('signed out, only the sign-in and the setup are open', () {
    expect(
      redirectFor(location: Routes.groups, hasServer: true, signedIn: false),
      Routes.signIn,
    );
    expect(
      redirectFor(location: Routes.signIn, hasServer: true, signedIn: false),
      isNull,
    );
    expect(
      redirectFor(location: Routes.setup, hasServer: true, signedIn: false),
      isNull,
    );
  });

  test('signed in, the sign-in and the setup lead to the groups', () {
    expect(
      redirectFor(location: Routes.signIn, hasServer: true, signedIn: true),
      Routes.groups,
    );
    expect(
      redirectFor(location: Routes.setup, hasServer: true, signedIn: true),
      Routes.groups,
    );
    expect(
      redirectFor(location: Routes.account, hasServer: true, signedIn: true),
      isNull,
    );
  });

  test('the invite page is always open', () {
    for (final (hasServer, signedIn) in [
      (false, false),
      (true, false),
      (true, true),
    ]) {
      expect(
        redirectFor(
          location: Routes.invite,
          hasServer: hasServer,
          signedIn: signedIn,
        ),
        isNull,
      );
    }
  });

  test('in guest mode, everything is open while signed out', () {
    for (final hasServer in [false, true]) {
      for (final location in [
        Routes.groups,
        Routes.account,
        Routes.setup,
        Routes.signIn,
      ]) {
        expect(
          redirectFor(
            location: location,
            hasServer: hasServer,
            signedIn: false,
            guestMode: true,
          ),
          isNull,
        );
      }
    }
    // Signed in, as always.
    expect(
      redirectFor(
        location: Routes.signIn,
        hasServer: true,
        signedIn: true,
        guestMode: true,
      ),
      Routes.groups,
    );
  });
}
