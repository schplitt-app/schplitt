import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/features/entries/domain/split.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// What the split editor holds: the method, who shares, what is in each
/// field and which values are locked. Open values split equally what the
/// locked ones leave and follow amount and participants ([refill]); a
/// value typed is locked (for shares too, which have no lock button: open
/// shares are 1 each). Values and locks of a method come back when it is
/// chosen again.
class SplitInput {
  SplitInput({
    required List<String> members,
    required this.method,
    required Set<String> sharing,
    Map<String, String> values = const {},
  }) : members = List.unmodifiable(members),
       sharing = {...sharing},
       controllers = {
         for (final member in members)
           member: TextEditingController(text: values[member] ?? ''),
       },
       // A stored expense's values, so a new amount does not replace them.
       locked = {...values.keys};

  /// In the order the editor lists them.
  final List<String> members;
  final Set<String> sharing;
  final Map<String, TextEditingController> controllers;

  /// Members whose value is kept when the open values are filled.
  final Set<String> locked;
  SplitKind method;
  final Map<SplitKind, Map<String, SplitField>> _typed = {};

  List<Participant> get participants => [
    for (final member in members)
      if (sharing.contains(member))
        (member: member, value: controllers[member]!.text),
  ];

  /// Switches to [next], bringing back its values and locks from before.
  void choose(SplitKind next) {
    _typed[method] = {
      for (final MapEntry(:key, :value) in controllers.entries)
        key: (value: value.text, locked: locked.contains(key)),
    };
    method = next;
    final saved = _typed[next] ?? const {};
    locked.clear();
    for (final MapEntry(:key, :value) in controllers.entries) {
      value.text = saved[key]?.value ?? '';
      if ((saved[key]?.locked ?? false) && sharing.contains(key)) {
        locked.add(key);
      }
    }
  }

  /// Who stops sharing loses value and lock; who joins gets an open value.
  void toggle(String member, {required bool on}) {
    if (on) {
      sharing.add(member);
    } else {
      sharing.remove(member);
    }
    locked.remove(member);
    controllers[member]!.text = '';
  }

  /// The user typed a value for [member]: it stays.
  void edited(String member) => locked.add(member);

  /// The user left [member]'s field: left empty, it takes its open part
  /// again. Whether that changed anything.
  bool left(String member) =>
      controllers[member]!.text.trim().isEmpty && locked.remove(member);

  void toggleLock(String member) {
    if (!locked.remove(member)) locked.add(member);
  }

  /// Fills in the open values.
  void refill(int? amount, int decimals, String locale) {
    final sharing = [
      for (final member in members)
        if (this.sharing.contains(member)) member,
    ];
    final filled = fillOpen(
      method,
      amount,
      [
        for (final member in sharing)
          (value: controllers[member]!.text, locked: locked.contains(member)),
      ],
      decimals,
      locale,
    );
    for (final (index, member) in sharing.indexed) {
      final controller = controllers[member]!;
      if (controller.text != filled[index]) controller.text = filled[index];
    }
  }

  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }
}

/// Method, participants and their values, with each share as the server
/// will compute it. [SplitEditor.payers] shows who paid how much instead:
/// fixed amounts that add up to the expense's (ADR 0005).
class SplitEditor extends StatelessWidget {
  const SplitEditor({
    required this.input,
    required this.preview,
    required this.names,
    required this.currency,
    required this.decimals,
    required this.showErrors,
    required this.enabled,
    required this.onChanged,
    super.key,
  }) : forPayers = false;

  /// [input] holds the payers, always with [SplitKind.exact].
  const SplitEditor.payers({
    required this.input,
    required this.preview,
    required this.names,
    required this.currency,
    required this.decimals,
    required this.showErrors,
    required this.enabled,
    required this.onChanged,
    super.key,
  }) : forPayers = true;

  final SplitInput input;
  final bool forPayers;

  /// `null` while the amount is not valid.
  final SplitPreview? preview;
  final String Function(String member) names;
  final String currency;
  final int decimals;
  final bool showErrors;
  final bool enabled;

  /// After a change to [input], for the form to rebuild and refill.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    const tabular = [FontFeature.tabularFigures()];
    final method = input.method;
    // The lock shows for values that have to add up.
    final lockable = method == SplitKind.percent || method == SplitKind.exact;

    String money(int minor) =>
        formatMoney(minor.abs(), currency, decimals, locale);
    String percent(int basisPoints) => NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: basisPoints % 100 == 0 ? 0 : 2,
    ).format(basisPoints.abs() / 100);

    final preview = this.preview;
    final problem = switch (preview) {
      NoParticipants() =>
        forPayers ? l10n.payersNone : l10n.splitNoParticipants,
      InvalidValues(:final members) when showErrors => l10n.splitInvalidValue(
        members.map(names).join(', '),
      ),
      ZeroValues(:final members) => l10n.splitZeroValue(
        members.map(names).join(', '),
      ),
      SumMismatch(method: SplitKind.percent, :final missing) =>
        missing > 0
            ? l10n.splitPercentOpen(percent(missing))
            : l10n.splitPercentOver(percent(missing)),
      SumMismatch(:final missing) =>
        missing > 0
            ? l10n.splitExactOpen(money(missing))
            : l10n.splitExactOver(money(missing)),
      _ => null,
    };
    final invalid = switch (preview) {
      InvalidValues(:final members) when showErrors => members.toSet(),
      ZeroValues(:final members) => members.toSet(),
      _ => const <String>{},
    };
    final shares = switch (preview) {
      SplitOk(:final shares) => shares,
      _ => const <String, int>{},
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!forPayers) ...[
          Text(l10n.split, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<SplitKind>(
            showSelectedIcon: false,
            segments: [
              for (final (kind, label) in [
                (SplitKind.equal, l10n.splitEqual),
                (SplitKind.shares, l10n.splitShares),
                (SplitKind.percent, l10n.splitPercent),
                (SplitKind.exact, l10n.splitExact),
              ])
                ButtonSegment(value: kind, label: Text(label)),
            ],
            selected: {method},
            onSelectionChanged: enabled
                ? (selected) {
                    input.choose(selected.single);
                    onChanged();
                  }
                : null,
          ),
          const SizedBox(height: 8),
        ],
        Text(switch (method) {
          _ when forPayers => l10n.payersHint,
          SplitKind.equal => l10n.splitEqualHint,
          SplitKind.shares => l10n.splitSharesHint,
          SplitKind.percent => l10n.splitPercentHint,
          SplitKind.exact => l10n.splitExactHint,
        }, style: theme.textTheme.bodyMedium?.copyWith(color: colors.muted)),
        const SizedBox(height: 8),
        for (final member in input.members)
          _ParticipantRow(
            name: names(member),
            on: input.sharing.contains(member),
            enabled: enabled,
            controller: method == SplitKind.equal
                ? null
                : input.controllers[member],
            valueLabel: switch (method) {
              SplitKind.shares => l10n.splitValueShares(names(member)),
              SplitKind.percent => l10n.splitValuePercent(names(member)),
              _ => l10n.splitValueExact(names(member)),
            },
            numeric: method == SplitKind.shares,
            suffix: method == SplitKind.percent ? '%' : null,
            invalid: invalid.contains(member),
            share: switch (shares[member]) {
              final share? => money(share),
              null => '',
            },
            tabular: tabular,
            onToggle: (on) {
              input.toggle(member, on: on);
              onChanged();
            },
            locked: lockable ? input.locked.contains(member) : null,
            lockLabel: input.locked.contains(member)
                ? l10n.splitUnlock(names(member))
                : l10n.splitLock(names(member)),
            onEdited: () {
              input.edited(member);
              onChanged();
            },
            onToggleLock: () {
              input.toggleLock(member);
              onChanged();
            },
            onLeft: () {
              if (input.left(member)) onChanged();
            },
          ),
        if (problem != null) ...[
          const SizedBox(height: 8),
          Text(
            problem,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _ParticipantRow extends StatelessWidget {
  const _ParticipantRow({
    required this.name,
    required this.on,
    required this.enabled,
    required this.controller,
    required this.valueLabel,
    required this.numeric,
    required this.suffix,
    required this.invalid,
    required this.share,
    required this.tabular,
    required this.locked,
    required this.lockLabel,
    required this.onToggle,
    required this.onEdited,
    required this.onToggleLock,
    required this.onLeft,
  });

  final String name;
  final bool on;
  final bool enabled;

  /// `null` for an equal split, which needs no values.
  final TextEditingController? controller;
  final String valueLabel;
  final bool numeric;
  final String? suffix;
  final bool invalid;
  final String share;
  final List<FontFeature> tabular;

  /// Whether the value is locked; `null` where it cannot be.
  final bool? locked;
  final String lockLabel;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdited;
  final VoidCallback onToggleLock;

  /// The value's field lost the focus.
  final VoidCallback onLeft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: on,
              onChanged: enabled ? (value) => onToggle(value ?? false) : null,
              title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          if (controller case final controller? when on)
            SizedBox(
              width: 96,
              // Says whose value it is; the row's name is a separate node.
              child: Semantics(
                label: valueLabel,
                child: Focus(
                  skipTraversal: true,
                  onFocusChange: (focused) {
                    if (!focused) onLeft();
                  },
                  child: TextField(
                    controller: controller,
                    enabled: enabled,
                    textAlign: TextAlign.end,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: !numeric,
                    ),
                    style: TextStyle(fontFeatures: tabular),
                    decoration: InputDecoration(
                      isDense: true,
                      suffixText: suffix,
                      errorText: invalid ? '' : null,
                      errorStyle: const TextStyle(height: 0, fontSize: 0),
                    ),
                    onChanged: (_) => onEdited(),
                  ),
                ),
              ),
            ),
          if (locked case final locked? when on && controller != null)
            IconButton(
              isSelected: locked,
              icon: const Icon(Icons.lock_open_outlined),
              selectedIcon: const Icon(Icons.lock),
              color: locked ? theme.colorScheme.primary : colors.muted,
              tooltip: lockLabel,
              visualDensity: VisualDensity.compact,
              onPressed: enabled ? onToggleLock : null,
            ),
          SizedBox(
            width: 96,
            child: Text(
              on ? share : '',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.muted,
                fontFeatures: tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
