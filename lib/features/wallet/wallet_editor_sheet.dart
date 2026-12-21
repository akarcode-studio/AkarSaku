import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/utils/card_number.dart';
import '../../core/utils/currency_input_formatter.dart';
import '../../core/widgets/formatters.dart';
import '../../shared/i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

/// Custom painter untuk motif background kartu (Ombak, Grid, Topo).
class CardPatternPainter extends CustomPainter {
  final String pattern;
  const CardPatternPainter(this.pattern);

  @override
  void paint(Canvas canvas, Size size) {
    if (pattern == 'plain') return;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    if (pattern == 'waves') {
      for (var i = 0; i < 5; i++) {
        final yBase = size.height * (0.2 + i * 0.17);
        final path = Path()..moveTo(0, yBase);
        for (double x = 0; x <= size.width; x += 12) {
          final y =
              yBase + math.sin((x / size.width) * math.pi * 2.2 + i * 0.8) * 14;
          path.lineTo(x, y);
        }
        canvas.drawPath(path, paint);
      }
    } else if (pattern == 'grid') {
      const step = 24.0;
      for (double x = 0; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (double y = 0; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    } else if (pattern == 'topo') {
      final center = Offset(size.width * 0.82, size.height * 0.25);
      for (var r = 24.0; r < size.width * 1.1; r += 26.0) {
        canvas.drawOval(
          Rect.fromCenter(center: center, width: r * 1.4, height: r),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CardPatternPainter oldDelegate) =>
      oldDelegate.pattern != pattern;
}

/// Modal Bottom Sheet untuk Tambah Rekening/Kartu Baru atau Edit & Kustomisasi Kartu.
class WalletEditorSheet extends StatefulWidget {
  final AkarSakuUiState state;
  final WalletCardModel? existing;
  final String? presetName;

  const WalletEditorSheet({
    super.key,
    required this.state,
    this.existing,
    this.presetName,
  });

  static Future<void> show(
    BuildContext context, {
    required AkarSakuUiState state,
    WalletCardModel? existing,
    String? presetName,
  }) async {
    state.setSheetOpen(true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WalletEditorSheet(
        state: state,
        existing: existing,
        presetName: presetName,
      ),
    );
    state.setSheetOpen(false);
  }

  @override
  State<WalletEditorSheet> createState() => _WalletEditorSheetState();
}

class _WalletEditorSheetState extends State<WalletEditorSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _balanceCtrl;
  late final TextEditingController _accountNumberCtrl;
  late final TextEditingController _last4Ctrl;
  late final TextEditingController _expiryCtrl;
  late final TextEditingController _limitCtrl;

  late String _type;
  late String _cardTheme;
  late String _cardBackground;
  String? _imagePath;
  bool _clearImage = false;

  static const _themes = <(String, String, List<Color>)>[
    ('emerald', 'Emerald', [Color(0xFF0B3C2D), Color(0xFF0F766E)]),
    ('ocean', 'Ocean', [Color(0xFF0F2942), Color(0xFF1D4ED8)]),
    ('sunset', 'Sunset', [Color(0xFF431407), Color(0xFFEA580C)]),
    ('midnight', 'Midnight', [Color(0xFF1E1B4B), Color(0xFF4F46E5)]),
    ('gold', 'Gold', [Color(0xFF3B1F0B), Color(0xFFD97706)]),
    ('slate', 'Slate', [Color(0xFF1E293B), Color(0xFF475569)]),
  ];

  static const _patterns = <(String, String)>[
    ('plain', 'Polos'),
    ('waves', 'Ombak'),
    ('grid', 'Grid'),
    ('topo', 'Topo'),
  ];

  static const _types = <(String, String)>[
    ('bank', 'Bank'),
    ('ewallet', 'E-Wallet'),
    ('cc', 'Kartu Kredit'),
    ('cash', 'Tunai'),
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? widget.presetName ?? '');
    // Kartu kredit: isian = tagihan (positif); disimpan negatif (utang).
    final isCc = e?.type == 'cc';
    _balanceCtrl = TextEditingController(
      text: formatRupiahInput(isCc ? -(e?.balance ?? 0) : (e?.balance ?? 0)),
    );
    _limitCtrl = TextEditingController(
      text: e?.creditLimit == null ? '' : formatRupiahInput(e!.creditLimit!),
    );
    _accountNumberCtrl = TextEditingController(text: e?.accountNumber ?? '');
    _last4Ctrl = TextEditingController(text: e?.rawLast4 ?? '');
    _expiryCtrl = TextEditingController(text: e?.rawExpiry ?? '');
    _type = (e?.type == 'pocket_group' || e == null) ? 'bank' : e.type;
    _cardTheme = e?.cardTheme ?? 'emerald';
    _cardBackground = e?.cardBackground ?? 'waves';
    _imagePath = e?.cardImagePath;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _accountNumberCtrl.dispose();
    _last4Ctrl.dispose();
    _expiryCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  List<Color> get _currentGradient => _themes
      .firstWhere((t) => t.$1 == _cardTheme, orElse: () => _themes.first)
      .$3;

  Future<void> _pickImage() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      final path = files.isEmpty ? null : files.first.path;
      if (path != null && path.isNotEmpty && mounted) {
        setState(() {
          _imagePath = path;
          _clearImage = false;
        });
      }
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka galeri foto'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama bank atau rekening wajib diisi'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final input = parseRupiahInput(_balanceCtrl.text, allowNegative: true);
    final isCc = _type == 'cc';
    final balance = isCc ? -input.abs() : input;
    final limit = parseRupiahInput(_limitCtrl.text);
    final creditLimit = isCc && limit > 0 ? limit : null;
    final accountNumber = _accountNumberCtrl.text.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final last4 = _last4Ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final rawExpiry = _expiryCtrl.text.trim();
    final expiry = formatExpiry(rawExpiry);
    if (rawExpiry.isNotEmpty && !isValidExpiry(expiry)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Format Berlaku harus MM/YY (contoh: 08/29)'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    if (widget.existing == null) {
      widget.state.onAddWallet?.call(
        name: name,
        type: _type,
        balance: balance,
        accountNumber: accountNumber,
        last4: last4,
        expiry: expiry,
        cardTheme: _cardTheme,
        cardBackground: _cardBackground,
        cardImagePath: _imagePath,
        creditLimit: creditLimit,
      );
    } else {
      widget.state.onUpdateWallet?.call(
        id: widget.existing!.id,
        name: name,
        type: _type,
        balance: balance,
        accountNumber: accountNumber,
        last4: last4,
        expiry: expiry,
        cardTheme: _cardTheme,
        cardBackground: _cardBackground,
        cardImagePath: _clearImage ? null : _imagePath,
        clearImage: _clearImage,
        creditLimit: creditLimit,
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final hasImage =
        _imagePath != null &&
        _imagePath!.isNotEmpty &&
        File(_imagePath!).existsSync();
    final previewBalance = parseRupiahInput(
      _balanceCtrl.text,
      allowNegative: true,
    );

    return Container(
      margin: const EdgeInsets.only(top: 56),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: p.border),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.existing == null
                  ? 'Tambah Rekening / Kartu'
                  : 'Edit & Kustomisasi Kartu',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 14),

            // LIVE PREVIEW KARTU
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                height: 158,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _currentGradient,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasImage)
                      Image.file(File(_imagePath!), fit: BoxFit.cover),
                    if (hasImage)
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.32),
                              Colors.black.withValues(alpha: 0.62),
                            ],
                          ),
                        ),
                      )
                    else
                      CustomPaint(painter: CardPatternPainter(_cardBackground)),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _nameCtrl.text.trim().isEmpty
                                ? 'Nama Bank / Kartu'
                                : _nameCtrl.text.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AkarFormat.rupiah(previewBalance),
                                style: AkarFormat.tabularStyle.copyWith(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    maskCardNumber(_last4Ctrl.text).isEmpty
                                        ? '•••• ••••'
                                        : maskCardNumber(_last4Ctrl.text),
                                    style: AkarFormat.tabularStyle.copyWith(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize: 12,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                  Text(
                                    'EXP ${formatExpiry(_expiryCtrl.text).isEmpty ? 'ACTIVE' : formatExpiry(_expiryCtrl.text)}',
                                    style: AkarFormat.tabularStyle.copyWith(
                                      color: Colors.white.withValues(
                                        alpha: 0.82,
                                      ),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // NAMA BANK / KARTU
            TextField(
              controller: _nameCtrl,
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                color: p.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                labelText: context.str('Nama Bank / Kartu'),
                hintText: context.str('Contoh: BCA, Mandiri, GoPay'),
                filled: true,
                fillColor: p.cardElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // TIPE REKENING
            Text(
              'Tipe Rekening',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _types.map((t) {
                final selected = _type == t.$1;
                return ChoiceChip(
                  label: Text(t.$2),
                  selected: selected,
                  onSelected: (_) => setState(() => _type = t.$1),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // SALDO
            TextField(
              controller: _balanceCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              inputFormatters: const [
                RupiahInputFormatter(allowNegative: true),
              ],
              style: AkarFormat.tabularStyle.copyWith(
                color: p.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: context.str(
                  _type == 'cc'
                      ? 'Tagihan Saat Ini (Rp)'
                      : 'Saldo Saat Ini (Rp)',
                ),
                prefixText: 'Rp ',
                filled: true,
                fillColor: p.cardElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_type == 'cc') ...[
              TextField(
                key: const Key('wallet-credit-limit'),
                controller: _limitCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                style: AkarFormat.tabularStyle.copyWith(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: context.str('Limit Kredit (Rp)'),
                  helperText: context.str(
                    'Kartu menampilkan sisa limit = limit − tagihan',
                  ),
                  prefixText: 'Rp ',
                  filled: true,
                  fillColor: p.cardElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // NO. REKENING / POCKET ID (untuk auto-match e-statement PDF)
            TextField(
              controller: _accountNumberCtrl,
              keyboardType: TextInputType.number,
              style: AkarFormat.tabularStyle.copyWith(
                color: p.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: context.str('No. Rekening / Pocket ID (opsional)'),
                hintText: context.str('Contoh: 1234567890'),
                helperText: context.str(
                  'Dipakai untuk cocokkan otomatis saat impor e-statement PDF',
                ),
                filled: true,
                fillColor: p.cardElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 4 DIGIT TERAKHIR + EXPIRY
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _last4Ctrl,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.number,
                    inputFormatters: [Last4CardDigitsFormatter()],
                    style: AkarFormat.tabularStyle.copyWith(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      labelText: context.str('4 Digit Terakhir'),
                      hintText: '1234',
                      filled: true,
                      fillColor: p.cardElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _expiryCtrl,
                    onChanged: (_) => setState(() {}),
                    maxLength: 5,
                    style: AkarFormat.tabularStyle.copyWith(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      labelText: context.str('Berlaku (MM/YY)'),
                      hintText: '08/29',
                      filled: true,
                      fillColor: p.cardElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // WARNA TEMA KARTU
            Text(
              'Warna Tema Kartu',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _themes.map((t) {
                final sel = _cardTheme == t.$1;
                return GestureDetector(
                  onTap: () => setState(() => _cardTheme = t.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: sel
                          ? p.accent.withValues(alpha: 0.16)
                          : p.cardElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: sel ? p.accent : p.border,
                        width: sel ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: t.$3),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          t.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // MOTIF BACKGROUND KARTU
            Text(
              'Motif Latar Kartu',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _patterns.map((pat) {
                final sel = _cardBackground == pat.$1;
                return ChoiceChip(
                  label: Text(pat.$2),
                  selected: sel,
                  onSelected: (_) => setState(() => _cardBackground = pat.$1),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // FOTO / GAMBAR LATAR KARTU
            Text(
              'Gambar / Foto Latar Kartu',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(AkarIcons.photo, size: 18),
                  label: Text(hasImage ? 'Ganti Gambar' : 'Pilih dari Galeri'),
                ),
                if (hasImage) ...[
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _imagePath = null;
                      _clearImage = true;
                    }),
                    icon: const Icon(
                      AkarIcons.delete,
                      size: 18,
                      color: AkarSemanticColors.danger,
                    ),
                    label: const Text(
                      'Hapus Foto',
                      style: TextStyle(color: AkarSemanticColors.danger),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),

            // TOMBOL SIMPAN
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _save,
                child: Text(
                  widget.existing == null
                      ? 'Simpan Rekening Baru'
                      : 'Simpan Perubahan Kartu',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
