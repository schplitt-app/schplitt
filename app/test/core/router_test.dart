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

  group('upFrom', () {
    String? up(String location, {bool hasServer = true, bool guest = false}) =>
        upFrom(
          location: Uri.parse(location),
          hasServer: hasServer,
          guestMode: guest,
        );
    String signInFrom(String from) =>
        Routes.connect(hasServer: true, from: Uri.parse(from));

    test('guests get back to where they opened the sign-in', () {
      for (final from in [Routes.groups, Routes.group('g1'), Routes.account]) {
        expect(up(signInFrom(from), guest: true), from);
        // Without a server, the setup comes first and leads back too.
        final setup = Routes.connect(hasServer: false, from: Uri.parse(from));
        expect(setup, startsWith(Routes.setup));
        expect(up(setup, hasServer: false, guest: true), from);
        // And so does the sign-in after it.
        expect(up(Routes.afterSetup(Uri.parse(setup)), guest: true), from);
      }
      expect(up(Routes.signedUp, guest: true), Routes.groups);
    });

    test('the setup opened from the sign-in leads back to it', () {
      expect(up(Routes.changeServer(Uri.parse(Routes.signIn))), Routes.signIn);
      final signIn = signInFrom(Routes.account);
      final setup = Routes.changeServer(Uri.parse(signIn));
      expect(up(setup, guest: true), signIn);
      expect(Routes.afterSetup(Uri.parse(setup)), signIn);
      // Back does not start signing in again.
      expect(
        up(Routes.changeServer(Uri.parse(Routes.signedUp))),
        Routes.signIn,
      );
    });

    test('the invite leads to the groups', () {
      expect(up(Routes.invite), Routes.groups);
      expect(up(Routes.invite, hasServer: false), Routes.groups);
    });

    test('the sign-in and the setup on first start leave the app', () {
      expect(up(Routes.setup, hasServer: false), isNull);
      expect(up(Routes.signIn), isNull);
      expect(Routes.afterSetup(Uri.parse(Routes.setup)), Routes.signIn);
      // Nothing is below the sign-in once guest mode is off.
      expect(up(signInFrom(Routes.account)), isNull);
    });

    test('leads only to pages of the app', () {
      for (final from in [
        'https://evil.example/groups',
        '//evil.example/groups',
        '/groups/a/b',
        '/invite',
        '/sign-in',
        '::',
      ]) {
        expect(
          up(
            Uri(
              path: Routes.signIn,
              queryParameters: {'from': from},
            ).toString(),
            guest: true,
          ),
          Routes.groups,
          reason: from,
        );
      }
    });
  });
}
