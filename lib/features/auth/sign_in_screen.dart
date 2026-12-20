import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../shared/providers/auth_providers.dart';
import '../../shared/i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

/// Layar Masuk / Daftar (Email + Password, Firebase Auth).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _register = false;
  var _busy = false;
  var _obscure = true;
  var _googleBusy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ref.read(firebaseAuthProvider);
    try {
      if (_register) {
        final cred = await auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        await cred.user?.updateDisplayName(_name.text.trim());
      } else {
        await auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = authErrorMessage(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleBusy = true;
      _error = null;
    });
    try {
      await signInWithGoogle(ref.read(firebaseAuthProvider));
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e.code));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      if (mounted) setState(() => _error = googleAuthErrorMessage(e.code));
    } on PlatformException catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e.code));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal masuk dengan Google. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Isi email dulu untuk reset password.');
      return;
    }
    try {
      await ref.read(firebaseAuthProvider).sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link reset password sudah dikirim.')),
      );
    } on FirebaseAuthException catch (e) {
      setState(() => _error = authErrorMessage(e.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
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
                    const Icon(
                      AkarIcons.catSpa,
                      size: 48,
                      color: AppTokens.brandEmerald,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'AkarSaku',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _register
                          ? 'Bikin akun baru, datamu tersimpan aman di cloud.'
                          : 'Masuk untuk lanjut mengatur uangmu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: t.textMuted),
                    ),
                    const SizedBox(height: 24),
                    if (_register) ...[
                      TextFormField(
                        key: const Key('auth-name'),
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: context.str('Nama panggilan'),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      key: const Key('auth-email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: context.str('Email'),
                      ),
                      validator: (v) =>
                          (v == null ||
                              !RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim()))
                          ? 'Email tidak valid'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('auth-password'),
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: [
                        _register
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      decoration: InputDecoration(
                        labelText: context.str('Password'),
                        suffixIcon: IconButton(
                          tooltip: _obscure ? 'Tampilkan' : 'Sembunyikan',
                          icon: Icon(
                            _obscure
                                ? AkarIcons.eye
                                : AkarIcons.eyeOff,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 8)
                          ? 'Minimal 8 karakter'
                          : null,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        key: const Key('auth-error'),
                        style: const TextStyle(color: AppTokens.semanticRose),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('auth-submit'),
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _register
                                  ? 'Daftar'
                                  : context.strAs('Masuk', 'Sign In'),
                            ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('auth-google'),
                      onPressed: (_busy || _googleBusy)
                          ? null
                          : _signInWithGoogle,
                      icon: _googleBusy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.g_mobiledata_rounded, size: 22),
                      label: Text(context.str('Masuk dengan Google')),
                    ),
                    if (!_register)
                      TextButton(
                        onPressed: _busy ? null : _resetPassword,
                        child: const Text('Lupa password?'),
                      ),
                    TextButton(
                      key: const Key('auth-toggle'),
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _register = !_register;
                              _error = null;
                            }),
                      child: Text(
                        _register
                            ? 'Sudah punya akun? Masuk'
                            : 'Belum punya akun? Daftar',
                      ),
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

/// Pesan error Firebase Auth yang ramah (tanpa membocorkan detail).
String authErrorMessage(String code) => switch (code) {
  'invalid-email' => 'Format email tidak valid.',
  'user-disabled' => 'Akun ini dinonaktifkan.',
  'user-not-found' ||
  'wrong-password' ||
  'invalid-credential' => 'Email atau password salah.',
  'email-already-in-use' => 'Email ini sudah terdaftar. Coba masuk.',
  'weak-password' => 'Password terlalu lemah.',
  'too-many-requests' => 'Terlalu banyak percobaan. Coba lagi nanti.',
  'network-request-failed' => 'Tidak ada koneksi internet.',
  'operation-not-allowed' =>
    'Login email belum diaktifkan di Firebase Console.',
  'sign-in-cancelled' => 'Login dibatalkan.',
  'network_error' => 'Tidak ada koneksi internet.',
  'missing-google-id-token' =>
    'Token Google tidak ditemukan. Pastikan Google Sign-In aktif di Firebase.',
  _ => 'Gagal masuk. Coba lagi.',
};

String googleAuthErrorMessage(GoogleSignInExceptionCode code) => switch (code) {
  GoogleSignInExceptionCode.canceled => 'Login Google dibatalkan.',
  GoogleSignInExceptionCode.interrupted =>
    'Proses login Google terganggu. Coba lagi.',
  GoogleSignInExceptionCode.clientConfigurationError ||
  GoogleSignInExceptionCode.providerConfigurationError => 'Konfigurasi Google Sign-In belum lengkap (aktifkan provider Google & SHA-1 di Firebase).',
  GoogleSignInExceptionCode.uiUnavailable =>
    'Layar login Google tidak tersedia saat ini.',
  _ => 'Gagal masuk dengan Google. Periksa koneksi internet dan coba lagi.',
};
