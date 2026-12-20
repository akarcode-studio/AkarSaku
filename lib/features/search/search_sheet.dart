import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/widgets/frosted_surface.dart';
import '../home/transaction_detail_sheet.dart';
import '../../core/widgets/formatters.dart';
import '../../core/theme/akar_icons.dart';

class SearchSheet extends StatefulWidget {
  final AkarSakuUiState state;

  const SearchSheet({super.key, required this.state});

  @override
  State<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<SearchSheet> {
  String _query = '';
  String _filter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final filtered = widget.state.transactions.where((tx) {
      final matchQuery =
          _query.isEmpty ||
          tx.title.toLowerCase().contains(_query.toLowerCase()) ||
          tx.accountName.toLowerCase().contains(_query.toLowerCase());
      final matchFilter =
          _filter == 'Semua' ||
          (_filter == 'Terverifikasi' && tx.verified) ||
          (_filter == 'BCA' && tx.accountName.contains('BCA'));
      return matchQuery && matchFilter;
    }).toList();

    return FrostedSurface(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      blurSigma: 20,
      tintColor: p.isDark
          ? const Color(0xFF0E1613).withValues(alpha: 0.95)
          : Colors.white.withValues(alpha: 0.96),
      borderColor: p.border,
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: context.str('Cari transaksi, merchant, atau bank...'),
              prefixIcon: const Icon(AkarIcons.search),
              filled: true,
              fillColor: p.cardElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: ['Semua', 'BCA', 'Terverifikasi'].map((f) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: filtered.length,
              separatorBuilder: (_, _) => Divider(color: p.border, height: 1),
              itemBuilder: (_, i) {
                final tx = filtered[i];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () {
                    Navigator.of(context).pop();
                    TransactionDetailSheet.show(
                      context,
                      state: widget.state,
                      tx: tx,
                    );
                  },
                  leading: Icon(tx.icon, color: p.accent),
                  title: Text(
                    tx.title,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  subtitle: Text(
                    '${tx.category} · ${tx.accountName} · ${tx.dateLabel}',
                    style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                  ),
                  trailing: Text(
                    AkarFormat.rupiah(
                      tx.amount,
                      masked: widget.state.privacyMode,
                    ),
                    style: AkarFormat.tabularStyle.copyWith(
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
