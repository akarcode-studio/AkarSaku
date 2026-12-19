import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/widgets/frosted_surface.dart';

class OnboardingSheet extends StatefulWidget {
  final AkarSakuUiState state;

  const OnboardingSheet({super.key, required this.state});

  @override
  State<OnboardingSheet> createState() => _OnboardingSheetState();
}

class _OnboardingSheetState extends State<OnboardingSheet> {
  late String _income;
  late int _payday;

  @override
  void initState() {
    super.initState();
    _income = widget.state.incomeType;
    _payday = widget.state.paydayDate;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    return FrostedSurface(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      blurSigma: 20,
      tintColor: p.isDark
          ? const Color(0xFF0E1613).withValues(alpha: 0.96)
          : Colors.white.withValues(alpha: 0.97),
      borderColor: p.border,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Atur Jatah Harian (30 Detik)',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tanggal gajian 31 otomatis menyesuaikan akhir bulan (Februari 28/29).',
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          const SizedBox(height: 16),
          Text(
            'Tipe Penghasilan (Cadangan Otomatis)',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['Tetap', 'Campuran', 'Tidak Tentu'].map((t) {
              return ChoiceChip(
                label: Text(t),
                selected: _income == t,
                onSelected: (_) => setState(() => _income = t),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tanggal Gajian',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              Text(
                'Tanggal $_payday',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: p.accent,
                ),
              ),
            ],
          ),
          Slider(
            value: _payday.toDouble(),
            min: 1,
            max: 31,
            divisions: 30,
            activeColor: p.accent,
            onChanged: (v) => setState(() => _payday = v.round()),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                widget.state.updateProfile(income: _income, payday: _payday);
                Navigator.pop(context);
              },
              child: const Text(
                'Terapkan ke Jatah Harian',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
