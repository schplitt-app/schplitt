import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/features/account/data/account_repository.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// What the user typed to get paid back; blank fields clear a part.
typedef PayeeInput = ({
  String paypalMe,
  String iban,
  String accountHolder,
  String wero,
});

final payeeEditorProvider = Provider<PayeeEditor>(PayeeEditor.new);

/// Saves where the user wants to be paid back (ADR 0011). Needs the
/// server: payment details are never in the offline store.
class PayeeEditor {
  PayeeEditor(this._ref);

  final Ref _ref;

  /// Replaces what was saved; the server checks the values and answers
  /// 422 with a `code` such as `invalid_iban`.
  Future<MeResponse> save(PayeeInput input) async {
    String? given(String text) => text.trim().isEmpty ? null : text;
    final response = await _ref
        .read(apiProvider)
        .getUsersApi()
        .updateMe(
          updateMeRequest: UpdateMeRequest(
            (request) => request.paymentDetails.replace(
              PaymentDetailsRequest(
                (details) => details
                  ..paypalMe = given(input.paypalMe)
                  ..iban = given(input.iban)
                  ..accountHolder = given(input.accountHolder)
                  ..wero = given(input.wero),
              ),
            ),
          ),
        );
    _ref.invalidate(meProvider);
    return response.requireData;
  }
}

/// Where a co-member wants to be paid back; `null` if they saved nothing,
/// left or have no account. Fetched when shown and gone with the screen
/// (`autoDispose`): never stored on the device (ADR 0011).
final FutureProviderFamily<
  PaymentDetailsResponse?,
  ({String groupId, String memberId})
>
paymentDetailsProvider = FutureProvider.autoDispose.family((ref, member) async {
  try {
    final response = await ref
        .watch(apiProvider)
        .getMembersApi()
        .getMemberPaymentDetails(
          groupId: member.groupId,
          memberId: member.memberId,
        );
    return response.requireData;
  } on DioException catch (error) {
    if (apiFailureOf(error) == ApiFailure.notFound) return null;
    rethrow;
  }
});
