import 'package:built_collection/built_collection.dart';
import 'package:built_value/serializer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_of/one_of.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The generated client (`packages/schplitt_api`) must write what the
/// server reads: dates without a time, and `oneOf` variants as their
/// fields plus `type`.
void main() {
  final serializers = standardSerializers;

  test('dates are written as days', () {
    final request = CreateExpenseRequest(
      (b) => b
        ..title = 'Pizza'
        ..spentOn = Date(2026, 11, 5)
        ..amount = 4200
        ..currency = 'EUR'
        ..payers = ListBuilder([
          PayerRequest(
            (p) => p
              ..memberId = '0190a000-0000-7000-8000-000000000001'
              ..amount = 4200,
          ),
        ])
        ..splitMethod = SplitMethod.equal
        ..shares = ListBuilder([
          ShareRequest(
            (s) => s.memberId = '0190a000-0000-7000-8000-000000000001',
          ),
        ]),
    );

    final json =
        serializers.serialize(
              request,
              specifiedType: const FullType(CreateExpenseRequest),
            )!
            as Map<String, Object?>;

    expect(json['spentOn'], '2026-11-05');
    expect(json.containsKey('note'), isFalse);
  });

  test('entries are read as the variant their type names', () {
    final payment = serializers.deserialize({
      'type': 'payment',
      'id': '0190a000-0000-7000-8000-0000000000aa',
      'fromMemberId': '0190a000-0000-7000-8000-000000000001',
      'toMemberId': '0190a000-0000-7000-8000-000000000002',
      'paidOn': '2026-11-05',
      'amount': 1000,
      'currency': 'EUR',
      'baseAmount': 1000,
      'version': 1,
    }, specifiedType: const FullType(EntryResponse))!;

    expect(
      (payment as EntryResponse).oneOf.value,
      isA<EntryResponseOneOf1>().having(
        (p) => p.paidOn,
        'paidOn',
        Date(2026, 11, 5),
      ),
    );
  });

  test('mutations are written with their type', () {
    final mutation = MutationRequest(
      (b) => b.oneOf = OneOf1<MutationRequestOneOf2>(
        value: MutationRequestOneOf2(
          (m) => m
            ..id = '0190a000-0000-7000-8000-0000000000bb'
            ..groupId = '0190a000-0000-7000-8000-0000000000cc'
            ..expenseId = '0190a000-0000-7000-8000-0000000000dd'
            ..version = 3
            ..type = MutationRequestOneOf2TypeEnum.deleteExpense,
        ),
      ),
    );

    final json = serializers.serialize(
      mutation,
      specifiedType: const FullType(MutationRequest),
    );

    expect(json, {
      'id': '0190a000-0000-7000-8000-0000000000bb',
      'groupId': '0190a000-0000-7000-8000-0000000000cc',
      'expenseId': '0190a000-0000-7000-8000-0000000000dd',
      'version': 3,
      'type': 'deleteExpense',
    });
  });
}
