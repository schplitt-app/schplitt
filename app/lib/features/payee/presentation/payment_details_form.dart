import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/features/payee/data/payee_repository.dart';
import 'package:schplitt/features/payee/domain/payee_rules.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [PaymentDetailsForm]: a bottom sheet on phones, a dialog on wide
/// screens. Completes with `true` once the details are saved.
Future<bool?> showPaymentDetailsForm(
  BuildContext context,
  PaymentDetailsResponse? details,
) {
  final form = PaymentDetailsForm(details: details);
  if (isWide(context)) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: form,
        ),
      ),
    );
  }
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      // Stays above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: form,
    ),
  );
}

/// Where the user wants to be paid back (ADR 0011): a PayPal.Me name, an
/// IBAN with an optional account holder and a Wero contact.
class PaymentDetailsForm extends ConsumerStatefulWidget {
  const PaymentDetailsForm({required this.details, super.key});

  /// What the user saved; `null` from servers before 0.1.0-rc.10.
  final PaymentDetailsResponse? details;

  @override
  ConsumerState<PaymentDetailsForm> createState() => _PaymentDetailsFormState();
}

class _PaymentDetailsFormState extends ConsumerState<PaymentDetailsForm> {
  final _formKey = GlobalKey<FormState>();
  late final _paypal = TextEditingController(
    text: widget.details?.paypalMe ?? '',
  );
  late final _iban = TextEditingController(
    text: switch (widget.details?.iban) {
      final iban? => formatIban(iban),
      null => '',
    },
  );
  late final _holder = TextEditingController(
    text: widget.details?.accountHolder ?? '',
  );
  late final _wero = TextEditingController(text: widget.details?.wero ?? '');
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The link to check follows the name as it is typed.
    _paypal.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _paypal
      ..removeListener(_changed)
      ..dispose();
    _iban.dispose();
    _holder.dispose();
    _wero.dispose();
    super.dispose();
  }

  static bool _blank(String? text) => (text ?? '').trim().isEmpty;

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(payeeEditorProvider).save((
        paypalMe: _paypal.text,
        iban: _iban.text,
        accountHolder: _holder.text,
        wero: _wero.text,
      ));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = apiFailureMessage(l10n, error);
      });
    }
  }

  Future<void> _check(Uri link) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).payeeOpenFailed;
    if (!await launchUrl(link, mode: LaunchMode.externalApplication)) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = paypalMeName(_paypal.text);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.payeeTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              l10n.payeeHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _paypal,
              enabled: !_saving,
              autocorrect: false,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: l10n.payeePaypal,
                helperText: l10n.payeePaypalHint,
                errorMaxLines: 3,
              ),
              validator: (value) =>
                  _blank(value) || paypalMeName(value!) != null
                  ? null
                  : l10n.payeePaypalInvalid,
            ),
            // Schplitt cannot tell whether the name exists: one look shows
            // it. The link is always built from the name.
            if (name != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => _check(paypalMeLink(name)),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(
                    '${l10n.payeePaypalCheck}: paypal.me/$name',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _iban,
              enabled: !_saving,
              autocorrect: false,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: l10n.payeeIban,
                errorMaxLines: 3,
              ),
              validator: (value) =>
                  _blank(value) || normalizeIban(value!) != null
                  ? null
                  : l10n.payeeIbanInvalid,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _holder,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.payeeHolder,
                helperText: l10n.payeeHolderHint,
                errorMaxLines: 3,
              ),
              validator: (value) {
                if (_blank(value)) return null;
                if (_blank(_iban.text)) return l10n.payeeHolderWithoutIban;
                return value!.trim().runes.length > 70
                    ? l10n.payeeHolderInvalid
                    : null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _wero,
              enabled: !_saving,
              autocorrect: false,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: l10n.payeeWero,
                helperText: l10n.payeeWeroHint,
                helperMaxLines: 3,
                errorMaxLines: 3,
              ),
              validator: (value) =>
                  _blank(value) || normalizeWero(value!) != null
                  ? null
                  : l10n.payeeWeroInvalid,
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 16),
              Text(error, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(l10n.save),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
