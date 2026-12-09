import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/currency_formatter.dart';
import '../../features/today/domain/daily_allowance_service.dart';
import '../providers/finance_providers.dart';
import '../providers/privacy_mode_provider.dart';

/// Sinkronisasi Jatah Harian ke Home Screen Widget native (Android AppWidget &
/// iOS UserDefaults). Selalu mematuhi [privacyModeProvider] (`Rp ••••••`).
abstract final class HomeWidgetSyncService {
  static const _channel = MethodChannel('com.akarcode.akarsaku/widget');

  static Map<String, String> buildPayload({
    required DailyAllowance allowance,
    required bool privacyMode,
    required bool hasAccounts,
  }) {
    final amountText = privacyMode
        ? CurrencyFormatter.masked
        : CurrencyFormatter.format(allowance.amount);
    final subtitleText = !hasAccounts
        ? 'Ketuk untuk mulai mengatur keuangan'
        : allowance.isDeficit
        ? 'Defisit · Hentikan belanja non-esensial'
        : '${allowance.daysUntilPayday} hari s/d gajian · cadangan ${allowance.reserveBps ~/ 100}%';
    return {'amountText': amountText, 'subtitleText': subtitleText};
  }

  static Future<void> pushUpdate({
    required DailyAllowance allowance,
    required bool privacyMode,
    required bool hasAccounts,
  }) async {
    final payload = buildPayload(
      allowance: allowance,
      privacyMode: privacyMode,
      hasAccounts: hasAccounts,
    );
    try {
      await _channel.invokeMethod<void>('updateAllowance', payload);
    } on MissingPluginException {
      // Aman di unit/widget test atau platform desktop.
    } on PlatformException {
      // Jangan ganggu UI utama bila widget OS tidak dipasang.
    }
  }
}

/// Provider pengamat otomatis yang mendorong update ke Home Screen Widget
/// setiap kali Jatah Harian atau Privacy Mode berubah.
final homeWidgetAutoSyncProvider = Provider<void>((ref) {
  final allowance = ref.watch(dailyAllowanceProvider);
  final privacy = ref.watch(privacyModeProvider);
  final hasAccounts = ref.watch(
    financeProvider.select((s) => s.accounts.isNotEmpty),
  );
  HomeWidgetSyncService.pushUpdate(
    allowance: allowance,
    privacyMode: privacy,
    hasAccounts: hasAccounts,
  );
});
