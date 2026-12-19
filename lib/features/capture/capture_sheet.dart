import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import 'package:flutter/services.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/frosted_surface.dart';
import '../../core/widgets/formatters.dart';

class CaptureSheet extends StatefulWidget {
  final AkarSakuUiState state;
  final int initialTab; // 0: Catat Cepat, 1: Impor PDF

  const CaptureSheet({super.key, required this.state, this.initialTab = 0});

  @override
  State<CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<CaptureSheet> {
  late int _tab;
  String _amountText = '35000';
  bool _isExpense = true;
  String _selectedCategory = 'Makan';

  // PDF Import flow: 0 = pick, 1 = password prompt, 2 = parsing, 3 = staging review
  int _pdfStep = 0;
  final TextEditingController _pdfPassCtrl = TextEditingController();
  bool _showReadyAccordion = false;

  final List<Map<String, dynamic>> _quickCats = const [
    {'label': 'Makan', 'icon': Icons.restaurant_rounded},
    {'label': 'Kopi', 'icon': Icons.coffee_rounded},
    {'label': 'Transport', 'icon': Icons.directions_car_rounded},
    {'label': 'Belanja', 'icon': Icons.shopping_bag_rounded},
    {'label': 'Tagihan', 'icon': Icons.receipt_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  void dispose() {
    _pdfPassCtrl.dispose();
    super.dispose();
  }

  void _pressKey(String key) {
    HapticFeedback.lightImpact();
    setState(() {
      if (key == 'DEL') {
        _amountText = _amountText.length > 1
            ? _amountText.substring(0, _amountText.length - 1)
            : '0';
      } else if (key == '000') {
        if (_amountText != '0' && _amountText.length <= 7) {
          _amountText += '000';
        }
      } else {
        _amountText = _amountText == '0' ? key : '$_amountText$key';
      }
    });
  }

  Future<void> _startParsing() async {
    setState(() => _pdfStep = 2);
    await Future.delayed(const Duration(milliseconds: 1100));
    if (mounted) setState(() => _pdfStep = 3);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final amountInt = int.tryParse(_amountText) ?? 0;

    return FrostedSurface(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      blurSigma: 20,
      tintColor: p.isDark
          ? const Color(0xFF0E1613).withValues(alpha: 0.94)
          : Colors.white.withValues(alpha: 0.96),
      borderColor: p.border,
      padding: EdgeInsets.fromLTRB(
        18,
        12,
        18,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.textMuted.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // 2 Top Tabs: Catat Cepat vs Impor PDF
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.cardElevated,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  _TabPill(
                    label: 'Catat Cepat',
                    active: _tab == 0,
                    palette: p,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  _TabPill(
                    label: 'Impor Mutasi PDF',
                    active: _tab == 1,
                    palette: p,
                    onTap: () => setState(() => _tab = 1),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (_tab == 0) ...[
              // Toggle Pengeluaran / Pemasukan
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Pengeluaran'),
                    selected: _isExpense,
                    onSelected: (_) => setState(() => _isExpense = true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Pemasukan'),
                    selected: !_isExpense,
                    onSelected: (_) => setState(() => _isExpense = false),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                AkarFormat.rupiah(amountInt),
                style: AkarFormat.tabularStyle.copyWith(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 14),

              // 5 Kategori Tersering (1-Tap)
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _quickCats.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final cat = _quickCats[i];
                    final sel = _selectedCategory == cat['label'];
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _selectedCategory = cat['label'] as String,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: sel ? p.accent : p.cardElevated,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              cat['icon'] as IconData,
                              size: 15,
                              color: sel ? p.onAccent : p.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              cat['label'] as String,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: sel ? p.onAccent : p.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Numeric Keypad
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                childAspectRatio: 2.3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children:
                    [
                      '1',
                      '2',
                      '3',
                      '4',
                      '5',
                      '6',
                      '7',
                      '8',
                      '9',
                      '000',
                      '0',
                      'DEL',
                    ].map((k) {
                      return Material(
                        color: p.cardElevated,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _pressKey(k),
                          child: Center(
                            child: k == 'DEL'
                                ? Icon(
                                    Icons.backspace_outlined,
                                    size: 19,
                                    color: p.textPrimary,
                                  )
                                : Text(
                                    k,
                                    style: AkarFormat.tabularStyle.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: p.textPrimary,
                                    ),
                                  ),
                          ),
                        ),
                      );
                    }).toList(),
              ),
              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: amountInt <= 0
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          widget.state.addQuickTransaction(
                            title: _selectedCategory,
                            category: _selectedCategory,
                            accountName: 'BCA Tahapan',
                            amount: amountInt,
                            isExpense: _isExpense,
                          );
                          Navigator.pop(context);
                        },
                  child: const Text(
                    'Simpan (< 3 Detik)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ] else ...[
              // TAB B: IMPOR E-STATEMENT PDF (On-Device + Password Prompt + Review by Exception)
              if (_pdfStep == 0) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: p.cardElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.accent.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.upload_file_rounded,
                        size: 38,
                        color: p.accent,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Unggah e-Statement PDF / CSV',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'BCA · BRI · Mandiri · BNI · SeaBank · Superbank · Jenius · Bank Jago',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                        ),
                        onPressed: () => setState(() => _pdfStep = 1),
                        icon: const Icon(Icons.lock_open_rounded, size: 18),
                        label: const Text('Simulasi PDF BCA Terkunci'),
                      ),
                    ],
                  ),
                ),
              ] else if (_pdfStep == 1) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'PDF Terkunci Password (On-Device)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Password hanya dipakai di perangkat untuk membuka file dan tidak pernah disimpan.',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pdfPassCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: context.str('Tanggal lahir (DDMMYYYY)'),
                    filled: true,
                    fillColor: p.cardElevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => _pdfPassCtrl.text = '15081998',
                      child: const Text('Isi Demo: 15081998'),
                    ),
                    const Spacer(),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                      ),
                      onPressed: _startParsing,
                      child: const Text('Buka & Parse'),
                    ),
                  ],
                ),
              ] else if (_pdfStep == 2) ...[
                const SizedBox(height: 16),
                CircularProgressIndicator(color: p.accent),
                const SizedBox(height: 14),
                Text(
                  '✓ Format BCA terdeteksi\n✓ Validasi Saldo Awal & Akhir cocok\n✓ Cek 3 lapis anti-duplikat...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.6,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
              ] else ...[
                // Staging Review by Exception
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AkarSemanticColors.safe.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    '✓ Saldo Awal & Akhir Valid · 14 Transaksi terbaca',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AkarSemanticColors.safe,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'PERLU TINJAUAN (2)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AkarSemanticColors.warning,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _ReviewRow(
                  title: 'QRIS WARUNG KOPI',
                  badge: 'Tebakan: Kopi',
                  amount: '-Rp 32.000',
                  palette: p,
                ),
                const SizedBox(height: 6),
                _ReviewRow(
                  title: 'Kopi Kenangan',
                  badge: 'Gabung Duplikat ✓',
                  amount: '-Rp 28.000',
                  palette: p,
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Siap Simpan / Terverifikasi (12)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  trailing: Icon(
                    _showReadyAccordion ? Icons.expand_less : Icons.expand_more,
                    color: p.textSecondary,
                  ),
                  onTap: () => setState(
                    () => _showReadyAccordion = !_showReadyAccordion,
                  ),
                ),
                if (_showReadyAccordion)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      '12 transaksi sudah otomatis cocok dengan kamus kategorimu dan transfer antar rekening telah dipasangkan.',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ),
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
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            '14 mutasi BCA berhasil diimpor & diverifikasi!',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: const Text(
                      'Konfirmasi Semua (14)',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final AkarPalette palette;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? palette.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: active ? palette.onAccent : palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final String title;
  final String badge;
  final String amount;
  final AkarPalette palette;

  const _ReviewRow({
    required this.title,
    required this.badge,
    required this.amount,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.cardElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    color: palette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: AkarFormat.tabularStyle.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
