import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/entries/domain/rates.dart';

/// No connection: every ECB lookup fails.
class OfflineRates implements EcbRates {
  @override
  Future<EcbLookup> lookup(String from, String to, String date) async =>
      const EcbFailed();
}
