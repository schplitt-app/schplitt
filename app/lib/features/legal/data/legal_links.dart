import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The operator's privacy policy and legal notice, as the chosen server
/// names them (`GET /api/v1/legal-links`). Each server has its own; the
/// app only links to them.
class LegalLinks {
  const LegalLinks({this.privacyPolicy, this.legalNotice});

  factory LegalLinks.from(LegalLinksResponse response) => LegalLinks(
    privacyPolicy: _page(response.privacyPolicyUrl),
    legalNotice: _page(response.legalNoticeUrl),
  );

  final Uri? privacyPolicy;
  final Uri? legalNotice;

  bool get isEmpty => privacyPolicy == null && legalNotice == null;

  /// Only absolute http(s) addresses; anything else the app could not
  /// open in a browser.
  static Uri? _page(String? value) {
    final uri = value == null ? null : Uri.tryParse(value);
    return uri != null &&
            uri.hasAuthority &&
            (uri.isScheme('https') || uri.isScheme('http'))
        ? uri
        : null;
  }
}

/// The links are a footnote: without a server, offline or with an older
/// server that doesn't know the endpoint, there are none.
final FutureProvider<LegalLinks> legalLinksProvider =
    FutureProvider.autoDispose((ref) async {
      try {
        final response = await ref
            .watch(apiProvider)
            .getLegalApi()
            .getLegalLinks();
        return LegalLinks.from(response.requireData);
      } on Exception {
        return const LegalLinks();
      }
    });
