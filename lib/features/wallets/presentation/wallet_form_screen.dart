import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:luxcie/app/theme/app_spacing.dart';
import 'package:luxcie/core/errors/repository_failure.dart';
import 'package:luxcie/core/money/money.dart';
import 'package:luxcie/core/widgets/money_input.dart';
import 'package:luxcie/core/widgets/section_header.dart';
import 'package:luxcie/core/widgets/visibility_icon.dart';
import 'package:luxcie/features/spaces/application/local_context_provider.dart';
import 'package:luxcie/features/spaces/domain/local_context.dart';
import 'package:luxcie/features/wallets/application/wallet_providers.dart';
import 'package:luxcie/features/wallets/domain/wallet.dart';
import 'package:luxcie/features/wallets/presentation/wallets_screen.dart';
import 'package:material_ui/material_ui.dart' hide Visibility;

class WalletFormScreen extends ConsumerWidget {
  const WalletFormScreen({super.key, this.id});
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(localContextProvider);
    final actions = ref.watch(walletActionsProvider);
    final entry = id == null ? null : ref.watch(walletProvider(id!));
    final wallet = entry?.value?.wallet;

    Widget body;
    if (scope.hasError || actions.hasError || (entry?.hasError ?? false)) {
      body = const Center(child: Text('Could not load wallet.'));
    } else if (scope.isLoading ||
        actions.isLoading ||
        (entry?.isLoading ?? false)) {
      body = const Center(child: CircularProgressIndicator());
    } else if (id != null && wallet == null) {
      body = const Center(child: Text('Wallet unavailable.'));
    } else {
      final local = scope.requireValue;
      body = _WalletForm(
        key: ValueKey((local.user.id, local.space.id, local.role, id)),
        local: local,
        actions: actions.requireValue,
        wallet: wallet,
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(id == null ? 'New wallet' : 'Wallet details')),
      body: SafeArea(child: body),
    );
  }
}

class _WalletForm extends StatefulWidget {
  const _WalletForm({
    super.key,
    required this.local,
    required this.actions,
    required this.wallet,
  });
  final LocalContext local;
  final WalletActions actions;
  final Wallet? wallet;

  @override
  State<_WalletForm> createState() => _WalletFormState();
}

class _WalletFormState extends State<_WalletForm> {
  final _form = GlobalKey<FormState>();
  late WalletKind? _kind = widget.wallet?.kind;
  Visibility _visibility = Visibility.private;
  late String _name;
  late Money _opening;
  bool _busy = false;
  String? _error;

  Future<void> _submit({bool changeArchive = false}) async {
    if (_busy) return;
    if (!changeArchive) {
      if (!_form.currentState!.validate()) return;
      _form.currentState!.save();
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final wallet = widget.wallet;
      if (changeArchive && wallet != null) {
        await widget.actions.setArchived(
          wallet.id,
          archived: !wallet.isArchived,
        );
      } else {
        await widget.actions.save(
          wallet: wallet,
          name: _name,
          kind: _kind,
          openingBalance: _opening,
          visibility: wallet?.visibility ?? _visibility,
        );
      }
      if (mounted) context.pop();
    } on RepositoryFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (failure) {
          PermissionDeniedFailure() => 'You cannot change this wallet.',
          NotFoundFailure() => 'Wallet unavailable.',
          ValidationFailure(:final message) => message,
          _ => 'Could not save changes. Try again.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = widget.wallet;
    final viewer = widget.local.role == SpaceRole.viewer;
    final readOnly = viewer && wallet?.visibility == Visibility.shared;
    final archived = wallet?.isArchived ?? false;
    final enabled = !_busy && !readOnly && !archived;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: Form(
        key: _form,
        onChanged: () {
          if (_error != null) setState(() => _error = null);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            TextFormField(
              enabled: enabled,
              initialValue: wallet?.name,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Wallet name'),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Enter a wallet name.' : null,
              onSaved: (value) => _name = value!.trim(),
            ),
            _Choices<WalletKind?>(
              title: 'Kind',
              values: const [...WalletKind.values, null],
              selected: _kind,
              label: (kind) => kind.label,
              onChanged: enabled
                  ? (kind) => setState(() => _kind = kind)
                  : null,
            ),
            MoneyInput(
              label: 'Opening balance',
              enabled: enabled,
              initialValue: wallet?.openingBalance,
              zeroWhenEmpty: wallet == null,
              allowNegative: true,
              onSaved: (value) => _opening = value,
            ),
            if (wallet == null && !widget.local.space.isHidden && !viewer)
              _Choices<Visibility>(
                title: 'Visibility',
                values: Visibility.values,
                selected: _visibility,
                label: (value) =>
                    value == Visibility.private ? 'Private' : 'Shared',
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _visibility = value),
              )
            else if (wallet != null)
              Row(
                spacing: AppSpacing.xs,
                children: [
                  VisibilityIcon(wallet.visibility),
                  Expanded(
                    child: Text(
                      wallet.visibility == Visibility.private
                          ? 'Private'
                          : 'Shared',
                    ),
                  ),
                ],
              ),
            if (_error case final message?)
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (readOnly)
              const Text('You have view-only access.')
            else if (archived)
              FilledButton(
                onPressed: _busy ? null : () => _submit(changeArchive: true),
                child: const Text('Restore wallet'),
              )
            else ...[
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(wallet == null ? 'Create wallet' : 'Save changes'),
              ),
              if (wallet != null)
                TextButton(
                  onPressed: _busy ? null : () => _submit(changeArchive: true),
                  child: const Text('Archive wallet'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.title,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });
  final String title;
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.xs,
    children: [
      SectionHeader(title),
      Wrap(
        spacing: AppSpacing.xs,
        children: [
          for (final value in values)
            ChoiceChip(
              label: Text(label(value)),
              selected: value == selected,
              onSelected: onChanged == null ? null : (_) => onChanged!(value),
            ),
        ],
      ),
    ],
  );
}
