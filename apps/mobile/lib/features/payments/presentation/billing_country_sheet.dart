import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_dialogs.dart';
import '../../../core/widgets/payment_provider_badges.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../domain/payment_methods_models.dart';
import 'add_new_card_screen.dart';

/// Reference Image 1 (`Add a payment method` modal sheet):
/// - Wallet badge header + `×` close button
/// - Searchable **Your billing country** dropdown with flags (`India`, `Philippines`, `Singapore`, `USA`, ...)
/// - **Choose your currency** dropdown (pilot settlement notice when non-INR picked)
/// - Radio-selectable saved tokenized cards with **`Set as default · Edit · Delete`** + **`Add a new card`**
/// - Bottom twin pill buttons: **`Cancel`** | **`Confirm`**
Future<void> showBillingCountryAndMethodsSheet(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.48 : 0.22),
    builder: (_) => const _BillingCountrySheet(),
  );
}

class _BillingCountrySheet extends ConsumerStatefulWidget {
  const _BillingCountrySheet();

  @override
  ConsumerState<_BillingCountrySheet> createState() => _BillingCountrySheetState();
}

class _BillingCountrySheetState extends ConsumerState<_BillingCountrySheet> {
  late BillingCountryOption _country;
  late String _currencyCode;
  String? _selectedCardId;
  bool _countryOpen = false;
  final _countrySearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final st = ref.read(paymentMethodsProvider);
    _country = st.billing.country;
    _currencyCode = st.billing.currencyCode;
    _selectedCardId = st.defaultCard?.id;
  }

  @override
  void dispose() {
    _countrySearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _editCardLabel(SavedPaymentMethod card) async {
    final ctrl = TextEditingController(text: card.holderName);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final next = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.45 : 0.22),
      builder: (ctx) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassContainer(
            borderRadius: 24,
            blurSigma: 26,
            boxShadow: const [],
            padding: const EdgeInsets.all(18),
            tintColor: isDark
                ? const Color(0xFF0B0B16).withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: 0.88),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Edit Card Label',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Per RBI guidelines, only nickname/holder label can be edited for ${card.networkBrand} ${card.maskedIdentifier}.',
                    style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Card Label / Holder Name'),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
                          child: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (next != null && next.isNotEmpty) {
      await ref.read(paymentMethodsProvider.notifier).editLabel(card.id, next);
      if (!mounted) return;
      showSprintXSnack(context, 'Card label updated!');
    }
  }

  void _confirmDelete(SavedPaymentMethod card) {
    showGlassConfirmDialog(
      context,
      title: 'Delete Saved Card?',
      icon: Icons.delete_outline_rounded,
      accentColor: const Color(0xFFDC2626),
      body: Text(
        'Revoke the RBI token for ${card.networkBrand} ${card.maskedIdentifier}? You can add it again anytime.',
      ),
      cancelLabel: 'Keep',
      confirmLabel: 'Delete Token',
      onConfirm: () {
        ref.read(paymentMethodsProvider.notifier).deleteMethod(card.id);
        showSprintXSnack(context, 'RBI token revoked & card deleted.');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final primary = Theme.of(context).colorScheme.primary;
    final st = ref.watch(paymentMethodsProvider);
    final q = _countrySearchCtrl.text.trim().toLowerCase();
    final filteredCountries = kBillingCountries
        .where((c) => c.name.toLowerCase().contains(q) || c.code.toLowerCase().contains(q))
        .toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        10,
        40,
        10,
        MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: GlassContainer(
          borderRadius: 30,
          blurSigma: 28,
          boxShadow: const [],
          tintColor: isDark
              ? const Color(0xFF0B0B16).withValues(alpha: 0.78)
              : Colors.white.withValues(alpha: 0.90),
          borderColor: isDark
              ? Colors.white.withValues(alpha: 0.30)
              : Colors.white.withValues(alpha: 0.95),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header row with Wallet Icon + Close button
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: titleColor),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add a payment method',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Provide your billing information, and select a payment method.',
                          style: TextStyle(fontSize: 13, color: subColor),
                        ),
                        const SizedBox(height: 16),

                        // Searchable Billing Country Dropdown
                        Text(
                          'Your billing country',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() => _countryOpen = !_countryOpen),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _countryOpen
                                    ? titleColor
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : Colors.black.withValues(alpha: 0.16)),
                                width: _countryOpen ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(_country.flag, style: const TextStyle(fontSize: 18)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _country.name,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: titleColor,
                                    ),
                                  ),
                                ),
                                Icon(
                                  _countryOpen
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: subColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_countryOpen) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : Colors.black.withValues(alpha: 0.10),
                              ),
                            ),
                            child: Column(
                              children: [
                                TextField(
                                  controller: _countrySearchCtrl,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    hintText: 'Search country (e.g. India, Philippines)',
                                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxHeight: 165),
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    itemCount: filteredCountries.length,
                                    itemBuilder: (_, i) {
                                      final c = filteredCountries[i];
                                      return ListTile(
                                        dense: true,
                                        leading: Text(c.flag, style: const TextStyle(fontSize: 18)),
                                        title: Text(c.name,
                                            style: const TextStyle(fontWeight: FontWeight.w600)),
                                        trailing: c.code == _country.code
                                            ? Icon(Icons.check_rounded, color: primary, size: 18)
                                            : null,
                                        onTap: () => setState(() {
                                          _country = c;
                                          _currencyCode = c.currencyCode;
                                          _countryOpen = false;
                                          _countrySearchCtrl.clear();
                                        }),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),

                        // Currency Dropdown
                        Text(
                          'Choose your currency',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: kBillingCountries.any((c) => c.currencyCode == _currencyCode)
                              ? _currencyCode
                              : 'INR',
                          decoration: const InputDecoration(isDense: true),
                          items: kBillingCountries
                              .map((c) => DropdownMenuItem(
                                    value: c.currencyCode,
                                    child: Text('${c.currencyLabel} · ${c.currencyCode}'),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _currencyCode = v);
                          },
                        ),
                        if (_currencyCode != 'INR') ...[
                          const SizedBox(height: 6),
                          const Text(
                            'Note: During the India pilot, checkout settles in INR (₹). Multi-currency settlement activates in Phase 11.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFFD97706),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        // Select Payment Method Cards
                        Text(
                          'Select payment method',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final card in st.savedCards) ...[
                          _SavedCardTile(
                            card: card,
                            selected: _selectedCardId == card.id,
                            onSelect: () => setState(() => _selectedCardId = card.id),
                            onSetDefault: () {
                              ref.read(paymentMethodsProvider.notifier).setDefault(card.id);
                              showSprintXSnack(context, '${card.maskedIdentifier} set as default!');
                            },
                            onEdit: () => _editCardLabel(card),
                            onDelete: () => _confirmDelete(card),
                          ),
                          const SizedBox(height: 8),
                        ],

                        // Add a new card row
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () async {
                            final added = await Navigator.of(context).push<SavedPaymentMethod>(
                              MaterialPageRoute<SavedPaymentMethod>(
                                builder: (_) => const AddNewCardScreen(),
                              ),
                            );
                            if (added != null && mounted) {
                              setState(() => _selectedCardId = added.id);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.20)
                                    : Colors.black.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.add_card_rounded, color: subColor, size: 20),
                                const SizedBox(width: 12),
                                Text(
                                  'Add a new card',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: titleColor,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const Spacer(),
                                Icon(Icons.chevron_right_rounded, color: subColor),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Cancel | Confirm twin pill buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
                              foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () async {
                              final cur = ref.read(paymentMethodsProvider).billing;
                              await ref.read(paymentMethodsProvider.notifier).updateBillingProfile(
                                    cur.copyWith(
                                      countryCode: _country.code,
                                      countryName: _country.name,
                                      currencyCode: _currencyCode,
                                    ),
                                  );
                              if (_selectedCardId != null) {
                                await ref
                                    .read(paymentMethodsProvider.notifier)
                                    .setDefault(_selectedCardId!);
                              }
                              if (!context.mounted) return;
                              showSprintXSnack(
                                context,
                                'Billing updated: ${_country.flag} ${_country.name} ($_currencyCode)',
                              );
                              Navigator.of(context).pop();
                            },
                            child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedCardTile extends StatelessWidget {
  const _SavedCardTile({
    required this.card,
    required this.selected,
    required this.onSelect,
    required this.onSetDefault,
    required this.onEdit,
    required this.onDelete,
  });

  final SavedPaymentMethod card;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onSetDefault;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white60 : const Color(0xFF475569);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onSelect,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected
              ? (isDark ? Colors.white.withValues(alpha: 0.10) : Colors.white)
              : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white.withValues(alpha: 0.6)),
          border: Border.all(
            color: selected
                ? titleColor
                : (isDark
                    ? Colors.white.withValues(alpha: 0.18)
                    : Colors.black.withValues(alpha: 0.12)),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: CardBrandBadge(brand: card.networkBrand, height: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${card.networkBrand} ${card.maskedIdentifier}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                      ),
                      if (card.isDefault) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Default',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(card.expiryLabel, style: TextStyle(fontSize: 11.5, color: subColor)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (!card.isDefault)
                        GestureDetector(
                          onTap: onSetDefault,
                          child: const Text(
                            'Set as default',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      GestureDetector(
                        onTap: onEdit,
                        child: const Text(
                          'Edit',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF7C3AED),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: onDelete,
                        child: const Text(
                          'Delete',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? titleColor : subColor,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

