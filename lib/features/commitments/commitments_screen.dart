import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import 'package:flutter/services.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/widgets/formatters.dart';

class CommitmentsScreen extends StatefulWidget {
  final AkarSakuUiState state;

  const CommitmentsScreen({super.key, required this.state});

  @override
  State<CommitmentsScreen> createState() => _CommitmentsScreenState();
}

class _CommitmentsScreenState extends State<CommitmentsScreen> {
  int _segment = 0; // 0: Tagihan & Cicilan, 1: Budget, 2: Tabungan

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final p = state.palette;

    final monthlyInstallment = (state.installmentPrice / state.installmentTenor)
        .round();
    final dailyImpact = (monthlyInstallment / 30).round();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 14,
        16,
        116,
      ),
      children: [
        Text(
          'Komitmen & Perencana',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 14),

        // Segmented Control
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: ['Tagihan', 'Budget', 'Tabungan'].asMap().entries.map((
              e,
            ) {
              final active = _segment == e.key;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _segment = e.key);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: active ? p.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: active ? p.onAccent : p.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        if (_segment == 0) ...[
          // Daftar Tagihan
          ...state.bills.map(
            (bill) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BentoCard(
                palette: p,
                onTap: () => state.markBillPaid(bill.id),
                child: Row(
                  children: [
                    Icon(
                      bill.isPaid
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: bill.isPaid
                          ? AkarSemanticColors.safe
                          : p.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bill.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            bill.dueLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      AkarFormat.rupiah(bill.amount, masked: state.privacyMode),
                      style: AkarFormat.tabularStyle.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Simulator Cicilan Baru
          BentoCard(
            palette: p,
            borderColor: p.accent.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SIMULATOR CICILAN BARU',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Harga Barang',
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                    Text(
                      AkarFormat.rupiah(
                        state.installmentPrice,
                        masked: state.privacyMode,
                      ),
                      style: AkarFormat.tabularStyle.copyWith(
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: state.installmentPrice.toDouble(),
                  min: 1000000,
                  max: 24000000,
                  divisions: 23,
                  activeColor: p.accent,
                  onChanged: (v) =>
                      state.updateInstallmentSim(price: v.round()),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tenor',
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                    Wrap(
                      spacing: 6,
                      children: [3, 6, 12].map((t) {
                        final sel = state.installmentTenor == t;
                        return ChoiceChip(
                          label: Text('${t}x'),
                          selected: sel,
                          onSelected: (_) =>
                              state.updateInstallmentSim(tenor: t),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AkarSemanticColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Dampak: Jatah harianmu akan turun ${AkarFormat.rupiah(dailyImpact, masked: state.privacyMode)}/hari (${AkarFormat.rupiah(monthlyInstallment, masked: state.privacyMode)}/bln).',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AkarSemanticColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else if (_segment == 1) ...[
          _BudgetBarCard(
            title: 'Makan & Kopi',
            used: 1680000,
            limit: 2000000,
            masked: state.privacyMode,
            palette: p,
          ),
          const SizedBox(height: 10),
          _BudgetBarCard(
            title: 'Transport & Bensin',
            used: 520000,
            limit: 1000000,
            masked: state.privacyMode,
            palette: p,
          ),
          const SizedBox(height: 10),
          _BudgetBarCard(
            title: 'Hiburan & Langganan',
            used: 640000,
            limit: 600000,
            masked: state.privacyMode,
            palette: p,
          ),
        ] else ...[
          BentoCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RUNWAY DANA DARURAT',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '4,2 Bulan Aman',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AkarSemanticColors.safe,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Bayar Diri Sendiri Dulu aktif: 15% otomatis ditandai saat gajian.',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BudgetBarCard extends StatelessWidget {
  final String title;
  final int used;
  final int limit;
  final bool masked;
  final AkarPalette palette;

  const _BudgetBarCard({
    required this.title,
    required this.used,
    required this.limit,
    required this.masked,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final pct = used / limit;
    final color = pct >= 1.0
        ? AkarSemanticColors.danger
        : (pct >= 0.8 ? AkarSemanticColors.warning : AkarSemanticColors.safe);

    return BentoCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              Text(
                '${(pct * 100).round()}%',
                style: AkarFormat.tabularStyle.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: palette.cardElevated,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${AkarFormat.rupiah(used, masked: masked)} / ${AkarFormat.rupiah(limit, masked: masked)}',
            style: AkarFormat.tabularStyle.copyWith(
              fontSize: 11.5,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
