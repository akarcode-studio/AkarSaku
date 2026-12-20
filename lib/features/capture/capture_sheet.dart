import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/formatters.dart';
import '../../core/widgets/frosted_surface.dart';
import '../../shared/i18n/app_text.dart';
import 'capture_bottom_sheet.dart';
import '../../core/theme/akar_icons.dart';

class CaptureSheet extends StatefulWidget {
  final AkarSakuUiState state;
  final int initialTab; // 0: Catat Cepat, 1: Impor PDF

  const CaptureSheet({super.key, required this.state, this.initialTab = 0});

  @override
  State<CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<CaptureSheet> {
  late int _tab;
  String _amountText = '0';
  bool _isExpense = true;
  String _selectedCategory = 'Makan';
  String? _selectedWalletName;

  final List<Map<String, dynamic>> _quickCats = const [
    {'label': 'Makan', 'icon': AkarIcons.catFood},
    {'label': 'Kopi', 'icon': Icons.coffee_rounded},
    {'label': 'Transport', 'icon': AkarIcons.catTransport},
    {'label': 'Belanja', 'icon': AkarIcons.catShopping},
    {'label': 'Tagihan', 'icon': AkarIcons.receipt},
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    if (widget.state.wallets.isNotEmpty) {
      _selectedWalletName = widget.state.wallets.first.name;
    }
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
        MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom +
            18,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.textMuted.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // 3 Top Tabs: Catat Cepat | Impor PDF | Foto Struk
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
                    label: 'Impor PDF',
                    active: _tab == 1,
                    palette: p,
                    onTap: () => setState(() => _tab = 1),
                  ),
                  _TabPill(
                    label: 'Foto Struk',
                    active: _tab == 2,
                    palette: p,
                    onTap: () => setState(() => _tab = 2),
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
              if (widget.state.wallets.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.state.wallets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final w = widget.state.wallets[i];
                      final sel =
                          (_selectedWalletName ??
                              widget.state.wallets.first.name) ==
                          w.name;
                      return ChoiceChip(
                        label: Text(w.name),
                        selected: sel,
                        onSelected: (_) =>
                            setState(() => _selectedWalletName = w.name),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),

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
                            accountName:
                                _selectedWalletName ??
                                (widget.state.wallets.isNotEmpty
                                    ? widget.state.wallets.first.name
                                    : 'Dompet Utama'),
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
            ] else if (_tab == 1) ...[
              // TAB B: IMPOR E-STATEMENT PDF NYATA (8 Bank, Syncfusion PDF on-device,
              // Password prompt, Anti-Duplikat Fingerprint, & StagingReviewScreen)
              const SizedBox(height: 360, child: ImportTab()),
            ] else ...[
              // TAB C: FOTO STRUK
              const _ReceiptCaptureTab(),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tab sederhana untuk memilih foto struk dari kamera atau galeri.
class _ReceiptCaptureTab extends StatefulWidget {
  const _ReceiptCaptureTab();

  @override
  State<_ReceiptCaptureTab> createState() => _ReceiptCaptureTabState();
}

class _ReceiptCaptureTabState extends State<_ReceiptCaptureTab> {
  final _picker = ImagePicker();
  File? _image;
  bool _loading = false;

  Future<void> _pick(ImageSource source) async {
    setState(() => _loading = true);
    try {
      final xfile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
      );
      if (xfile != null) setState(() => _image = File(xfile.path));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 360,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_image != null) ...[
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(_image!, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Foto struk terpilih. Fitur ekstraksi otomatis segera hadir.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: 0.6),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => setState(() => _image = null),
              child: const Text('Ganti Foto'),
            ),
          ] else if (_loading) ...[
            const CircularProgressIndicator(),
          ] else ...[
            const Icon(Icons.receipt_long_rounded, size: 56),
            const SizedBox(height: 16),
            const Text(
              'Foto struk belanja untuk dicatat',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, size: 18),
                  label: const Text('Kamera'),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: const Text('Galeri'),
                ),
              ],
            ),
          ],
        ],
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
