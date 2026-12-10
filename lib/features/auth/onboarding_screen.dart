import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/providers/auth_providers.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/i18n/app_text.dart';

/// Onboarding user baru: profil dasar untuk menghitung Jatah Harian.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: ref.read(authUserProvider).value?.displayName ?? '',
  );
  var _income = IncomeType.fixed;
  var _payday = 25;
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    await ref
        .read(financeProvider.notifier)
        .updateProfile(
          UserProfile(
            displayName: _name.text.trim(),
            incomeType: _income,
            paydayDate: _payday,
          ),
        );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Kenalan dulu, yuk',
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dipakai untuk menghitung Jatah Harian-mu sampai gajian berikutnya.',
                      style: TextStyle(color: t.textMuted),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      key: const Key('onb-name'),
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 40,
                      decoration: InputDecoration(
                        labelText: context.str('Nama panggilan'),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Text('Jenis penghasilan', style: text.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final i in IncomeType.values)
                          ChoiceChip(
                            label: Text(i.label),
                            selected: _income == i,
                            onSelected: (_) => setState(() => _income = i),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cadangan ${(_income.reserveFactor * 100).round()}% disisihkan dari saldo bebas.',
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      key: const Key('onb-payday'),
                      initialValue: _payday,
                      decoration: InputDecoration(
                        labelText: context.str(
                          'Tanggal gajian / pemasukan utama',
                        ),
                      ),
                      items: [
                        for (var d = 1; d <= 31; d++)
                          DropdownMenuItem(value: d, child: Text('Tanggal $d')),
                      ],
                      onChanged: (v) => setState(() => _payday = v ?? _payday),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('onb-save'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: _busy ? null : _save,
                      child: const Text('Lanjut'),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => ref.read(firebaseAuthProvider).signOut(),
                      child: Text(context.strAs('Keluar', 'Sign Out')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
