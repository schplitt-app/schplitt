import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/features/balances/domain/balances.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';

/// A group's balances, worked out once per change of its entries.
final ProviderFamily<AsyncValue<Balances>, String> balancesProvider =
    Provider.family(
      (ref, groupId) =>
          ref.watch(entriesProvider(groupId)).whenData(Balances.of),
    );
