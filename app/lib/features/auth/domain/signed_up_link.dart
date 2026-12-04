/// Whether [uri] is the link from the web app's page for people who just
/// signed up (`/signed-up`): `schplitt://signed-up` from its button, or
/// `https://<host>/signed-up` as an App Link.
bool isSignedUpLink(Uri uri) => switch (uri.scheme.toLowerCase()) {
  'schplitt' => uri.host.toLowerCase() == 'signed-up',
  'https' || 'http' => uri.path == '/signed-up',
  _ => false,
};
