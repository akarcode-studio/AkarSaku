import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/card_number.dart';
import '../../../shared/models/account.dart';
import '../../../shared/providers/finance_providers.dart';
import '../../../shared/i18n/app_text.dart';

/// Modal Bottom Sheet untuk kustomisasi tema warna, wallpaper (pola / foto),
/// nomor samaran, dan expiry pada Visual Card.
class CardCustomizeSheet extends ConsumerStatefulWidget {
  const CardCustomizeSheet({super.key, required this.account});

  final Account account;

  static Future<void> show(BuildContext context, Account account) =>
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => CardCustomizeSheet(account: account),
      );

  @override
  ConsumerState<CardCustomizeSheet> createState() => _CardCustomizeSheetState();
}

class _CardCustomizeSheetState extends ConsumerState<CardCustomizeSheet> {
  static const _themes = <(String, String, Color)>[
    ('emerald', 'Emerald', AppTokens.brandEmerald),
    ('ocean', 'Ocean', Color(0xFF0EA5E9)),
    ('sunset', 'Sunset', Color(0xFFF97316)),
    ('midnight', 'Midnight', Color(0xFF312E81)),
    ('gold', 'Gold', Color(0xFFCA8A04)),
    ('slate', 'Slate', Color(0xFF64748B)),
  ];

  static const _wallpapers = <(String?, String)>[
    (null, 'Polos'),
    ('waves', 'Gelombang'),
    ('grid', 'Grid'),
    ('topo', 'Topo'),
  ];

  late String _theme;
  String? _wallpaper;
  late final TextEditingController _maskedCtrl;
  late final TextEditingController _expiryCtrl;

  @override
  void initState() {
    super.initState();
    _theme = widget.account.cardTheme;
    _wallpaper = widget.account.cardWallpaper;
    final existingDigits = (widget.account.maskedNumber ?? '').replaceAll(
      RegExp(r'\D'),
      '',
    );
    _maskedCtrl = TextEditingController(
      text: existingDigits.length >= 4
          ? existingDigits.substring(existingDigits.length - 4)
          : '',
    );
    _expiryCtrl = TextEditingController(
      text: formatExpiry(widget.account.expiry),
    );
  }

  @override
  void dispose() {
    _maskedCtrl.dispose();
    _expiryCtrl.dispose();
    super.dispose();
  }

  bool get _last4Ok {
    final d = _maskedCtrl.text.trim();
    return d.isEmpty || d.length == 4;
  }

  bool get _expiryOk {
    final e = _expiryCtrl.text.trim();
    return e.isEmpty || isValidExpiry(e);
  }

  bool get _isCustomImage =>
      _wallpaper != null &&
      !const {'waves', 'grid', 'topo'}.contains(_wallpaper);

  Future<void> _pickWallpaperImage() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    final path = files.isEmpty ? null : files.first.path;
    if (path != null && mounted) {
      HapticFeedback.lightImpact();
      setState(() => _wallpaper = path);
    }
  }

  void _save() {
    HapticFeedback.lightImpact();
    // Hanya 4 digit terakhir yang disimpan; nomor lengkap dibuang.
    final masked = maskCardNumber(_maskedCtrl.text);
    final expiry = _expiryCtrl.text.trim();
    ref
        .read(financeProvider.notifier)
        .updateAccount(
          widget.account.copyWith(
            cardTheme: _theme,
            cardWallpaper: _wallpaper,
            clearCardWallpaper: _wallpaper == null,
            maskedNumber: masked.isEmpty ? widget.account.maskedNumber : masked,
            expiry: expiry.isEmpty ? widget.account.expiry : expiry,
          ),
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.bgCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusHero),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kustomisasi Kartu · ${widget.account.name}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Text(
              'Tema Warna',
              style: TextStyle(
                color: t.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (key, label, color) in _themes)
                  ChoiceChip(
                    avatar: CircleAvatar(backgroundColor: color, radius: 7),
                    label: Text(label),
                    selected: _theme == key,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _theme = key);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Latar / Wallpaper Kartu',
              style: TextStyle(
                color: t.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (key, label) in _wallpapers)
                  ChoiceChip(
                    label: Text(label),
                    selected: _wallpaper == key,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _wallpaper = key);
                    },
                  ),
                ActionChip(
                  avatar: const Icon(Icons.image_rounded, size: 16),
                  label: Text(_isCustomImage ? 'Ganti Foto' : 'Pilih Foto'),
                  onPressed: _pickWallpaperImage,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _maskedCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [Last4CardDigitsFormatter()],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: context.str('4 Digit Terakhir'),
                      prefixText: '•••• ',
                      hintText: '4821',
                      helperText: context.str('Opsional, tepat 4 digit'),
                      errorText: _last4Ok ? null : context.str('Harus 4 digit'),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _expiryCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ExpiryFormatter()],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: context.str('Expiry'),
                      hintText: '08/28',
                      helperText: 'MM/YY',
                      errorText: _expiryOk ? null : 'MM/YY',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: (_expiryOk && _last4Ok) ? _save : null,
                child: const Text('Simpan Tampilan Kartu'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
