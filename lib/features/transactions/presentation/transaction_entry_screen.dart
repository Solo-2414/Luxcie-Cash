import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:luxcie/app/theme/app_spacing.dart';
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/core/time/clock.dart';
import 'package:luxcie/core/widgets/empty_state.dart';
import 'package:luxcie/core/widgets/money_input.dart';
import 'package:luxcie/core/widgets/section_header.dart';
import 'package:luxcie/core/widgets/visibility_icon.dart';
import 'package:luxcie/features/categories/domain/category.dart';
import 'package:luxcie/features/spaces/application/local_context_provider.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/transactions/application/transaction_entry_providers.dart';
import 'package:luxcie/features/transactions/domain/transaction.dart';
import 'package:luxcie/features/transactions/domain/transaction_type.dart';
import 'package:luxcie/features/transactions/presentation/add_transaction_button.dart';
import 'package:luxcie/features/wallets/application/wallet_providers.dart';
import 'package:luxcie/features/wallets/domain/wallet.dart';
import 'package:material_ui/material_ui.dart' hide Visibility;

class TransactionEntryScreen extends ConsumerWidget {
  const TransactionEntryScreen({super.key, this.id});
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(localContextProvider);
    final rows = ref.watch(walletsProvider);
    final actions = ref.watch(entryActionsProvider);
    final original = id == null
        ? null
        : ref.watch(entryTransactionProvider(id!));
    final error = scope.error ?? rows.error ?? actions.error ?? original?.error;
    Widget body;
    if (error != null) {
      body = Center(
        child: Text(entryFailure(error), textAlign: TextAlign.center),
      );
    } else if (scope.isLoading ||
        rows.isLoading ||
        actions.isLoading ||
        (original?.isLoading ?? false)) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final local = scope.requireValue;
      final wallets = [
        for (final row in rows.requireValue)
          if (!row.wallet.isArchived &&
              (local.role != SpaceRole.viewer ||
                  row.wallet.visibility == Visibility.private ||
                  original?.value?.visibilityOverride == Visibility.private))
            row.wallet,
      ];
      final transaction = original?.requireValue;
      if (wallets.isEmpty && transaction == null) {
        body = Center(
          child: SingleChildScrollView(
            child: EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              message: 'Create a wallet to record a transaction.',
              actionLabel: 'Create wallet',
              onAction: () => context.push<void>('/wallets/new'),
            ),
          ),
        );
      } else if (transaction?.effectiveVisibility == Visibility.shared &&
          local.role == SpaceRole.viewer) {
        body = const Center(child: Text('You have view-only access.'));
      } else {
        body = _EntryForm(
          key: ValueKey((local.space.id, local.user.id, id)),
          wallets: wallets,
          original: transaction,
          local: local,
          actions: actions.requireValue,
        );
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(id == null ? 'Add transaction' : 'Edit transaction'),
      ),
      body: SafeArea(child: body),
    );
  }
}

class _EntryForm extends ConsumerStatefulWidget {
  const _EntryForm({
    super.key,
    required this.wallets,
    required this.original,
    required this.local,
    required this.actions,
  });
  final List<Wallet> wallets;
  final Transaction? original;
  final LocalContext local;
  final EntryActions actions;

  @override
  ConsumerState<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends ConsumerState<_EntryForm> {
  final _form = GlobalKey<FormState>();
  late String? _walletId;
  late TransactionType _type;
  late String? _categoryId;
  late DateTime _day;
  late Money _amount;
  String? _note;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final original = widget.original;
    final defaults = ref.read(entryDefaultsProvider);
    _type = original?.type ?? defaults.type;
    _categoryId = original?.categoryId;
    _walletId =
        original?.walletId ??
        (widget.wallets.any((w) => w.id == defaults.walletId)
            ? defaults.walletId
            : widget.wallets.firstOrNull?.id);
    _day = original == null
        ? DateUtils.dateOnly(ref.read(clockProvider)().toLocal())
        : DateTime.parse(original.date);
  }

  Future<void> _pickDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && day != null) setState(() => _day = day);
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    final original = widget.original;
    final draft = TransactionDraft(
      walletId: _walletId!,
      categoryId: _categoryId!,
      amount: _amount,
      type: _type,
      date: _day.toIso8601String().split('T').first,
      note: _note,
      visibilityOverride: original?.visibilityOverride,
    );
    await _run(() async {
      final saved = await widget.actions.save(original?.id, draft);
      if (mounted) ref.read(entryDefaultsProvider.notifier).remember(saved);
      return (
        id: saved.id,
        change: original == null ? EntryChange.added : EntryChange.updated,
      );
    });
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text('This will update your wallet balance.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final id = widget.original!.id;
    await _run(() async {
      await widget.actions.delete(id);
      return (id: id, change: EntryChange.deleted);
    });
  }

  Future<void> _run(Future<EntryResult> Function() operation) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await operation();
      if (mounted) context.pop(result);
    } on RepositoryFailure catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = entryFailure(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.original;
    final categories = ref.watch(entryCategoriesProvider(_type));
    final canDelete =
        original != null &&
        (widget.local.role == SpaceRole.owner ||
            original.createdBy == widget.local.user.id);
    final walletAvailable = widget.wallets.any(
      (wallet) => wallet.id == _walletId,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: AbsorbPointer(
        absorbing: _busy,
        child: Form(
          key: _form,
          onChanged: () {
            if (_error != null) setState(() => _error = null);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              MoneyInput(
                label: 'Amount',
                large: true,
                requirePositive: true,
                initialValue: original?.amount,
                onSaved: (amount) => _amount = amount,
              ),
              _TypeSelector(
                type: _type,
                onChanged: (type) {
                  if (_type == type) return;
                  setState(() {
                    _type = type;
                    _categoryId = null;
                    _error = null;
                  });
                },
              ),
              categories.when(
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => Text(entryFailure(error)),
                data: (items) => _CategoryField(
                  key: ValueKey(_type),
                  items: items,
                  selected: _categoryId,
                  original: original?.type == _type ? original : null,
                  onChanged: (id) => _categoryId = id,
                ),
              ),
              DropdownButtonFormField<String>(
                key: ValueKey((_walletId, walletAvailable)),
                initialValue: walletAvailable ? _walletId : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Wallet'),
                items: [
                  for (final w in widget.wallets)
                    DropdownMenuItem(
                      value: w.id,
                      child: Row(
                        spacing: AppSpacing.xs,
                        children: [
                          VisibilityIcon(w.visibility),
                          Expanded(
                            child: Text(
                              w.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                onChanged: (id) => setState(() => _walletId = id),
                validator: (id) =>
                    id == null ? 'Choose an active wallet.' : null,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Date'),
                subtitle: Text(
                  MaterialLocalizations.of(context).formatFullDate(_day),
                ),
                onTap: _pickDay,
              ),
              TextFormField(
                initialValue: original?.note,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
                onSaved: (value) =>
                    _note = (value ?? '').trim().isEmpty ? null : value!.trim(),
              ),
              if (_error case final error?) _ErrorText(error),
              FilledButton(
                onPressed:
                    _busy ||
                        !categories.hasValue ||
                        categories.hasError ||
                        categories.isLoading
                    ? null
                    : _save,
                child: Text(
                  original == null ? 'Save transaction' : 'Save changes',
                ),
              ),
              if (canDelete)
                TextButton(
                  onPressed: _busy ? null : _delete,
                  child: const Text('Delete transaction'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.type, required this.onChanged});
  final TransactionType type;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final vertical =
            MediaQuery.textScalerOf(context)
                    .scale(theme.textTheme.labelLarge!.fontSize!) *
                18 >
            constraints.maxWidth;
        return ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: kMinInteractiveDimension * (vertical ? 2 : 1),
          ),
          child: SegmentedButton<TransactionType>(
            direction: vertical ? Axis.vertical : Axis.horizontal,
            style: SegmentedButton.styleFrom(
              backgroundColor: theme.colorScheme.surface,
              selectedBackgroundColor: theme.colorScheme.secondaryContainer,
              selectedForegroundColor: theme.colorScheme.onSecondaryContainer,
              side: BorderSide(color: theme.colorScheme.outline),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
            ),
            segments: const [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text('Expense'),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text('Income'),
              ),
            ],
            selected: {type},
            onSelectionChanged: (selection) => onChanged(selection.single),
          ),
        );
      },
    );
  }
}

class _CategoryField extends FormField<String> {
  _CategoryField({
    super.key,
    required List<Category> items,
    required String? selected,
    required Transaction? original,
    required ValueChanged<String> onChanged,
  }) : super(
         initialValue: selected,
         autovalidateMode: AutovalidateMode.onUserInteraction,
         validator: (id) =>
             id != null &&
                 (items.any((c) => c.id == id) || id == original?.categoryId)
             ? null
             : 'Choose a category.',
         builder: (field) {
           final labels = {
             for (final item in items) item.id: item.name,
             if (original != null &&
                 field.value == original.categoryId &&
                 !items.any((item) => item.id == original.categoryId))
               original.categoryId: original.categoryName,
           };
           return Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             spacing: AppSpacing.xs,
             children: [
               const SectionHeader('Category'),
               Wrap(
                 spacing: AppSpacing.xs,
                 children: [
                   for (final entry in labels.entries)
                     ChoiceChip(
                       label: Text(entry.value),
                       selected: field.value == entry.key,
                       onSelected: (_) {
                         field.didChange(entry.key);
                         onChanged(entry.key);
                       },
                     ),
                 ],
               ),
               if (field.errorText case final message?) _ErrorText(message),
             ],
           );
         },
       );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
