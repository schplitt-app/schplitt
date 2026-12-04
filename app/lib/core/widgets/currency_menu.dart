import 'package:material_ui/material_ui.dart';

/// The code in [text] if it is one of [codes], else `null`: a code typed
/// into a [CurrencyMenu] counts like one picked from its list.
String? currencyCodeIn(String text, List<String> codes) {
  final code = text.trim().toUpperCase();
  return codes.contains(code) ? code : null;
}

/// Picks a currency from [codes], filtering as one types. The code is
/// selected when the field gets focus, so typing replaces it instead of
/// adding to it ("EURCHF").
///
/// Forms that also take a typed code pass a [controller] and read it with
/// [currencyCodeIn] when they are submitted.
class CurrencyMenu extends StatefulWidget {
  const CurrencyMenu({
    required this.currency,
    required this.codes,
    required this.label,
    required this.onSelected,
    this.controller,
    this.enabled = true,
    this.helperText,
    this.errorText,
    super.key,
  });

  /// The code shown at first.
  final String currency;

  /// What the list offers; empty while loading, then only [currency].
  final List<String> codes;
  final String label;
  final ValueChanged<String> onSelected;
  final TextEditingController? controller;
  final bool enabled;
  final String? helperText;
  final String? errorText;

  @override
  State<CurrencyMenu> createState() => _CurrencyMenuState();
}

class _CurrencyMenuState extends State<CurrencyMenu> {
  TextEditingController? _own;

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  void _selectAllOnFocus(bool focused) {
    if (!focused) return;
    // After the tap that brought focus has placed the cursor.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Focus(
    // Watches the field's focus without taking any. A focus node of the
    // menu's own would make it reset a typed code when focus leaves.
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: _selectAllOnFocus,
    child: DropdownMenu<String>(
      controller: _controller,
      initialSelection: widget.currency,
      errorText: widget.errorText,
      enabled: widget.enabled && widget.codes.isNotEmpty,
      expandedInsets: EdgeInsets.zero,
      enableFilter: true,
      requestFocusOnTap: true,
      menuHeight: 320,
      label: Text(widget.label),
      helperText: widget.helperText,
      onSelected: (code) {
        if (code != null) widget.onSelected(code);
      },
      dropdownMenuEntries: [
        for (final code
            in widget.codes.isEmpty ? [widget.currency] : widget.codes)
          DropdownMenuEntry(value: code, label: code),
      ],
    ),
  );
}
