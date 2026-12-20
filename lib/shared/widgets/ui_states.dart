import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

/// Skeleton shimmer berbentuk identik kartu Bento (zero layout shift).
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.height = 96,
    this.radius = AppTokens.radiusBento,
    this.width,
  });
  final double height;
  final double? width;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final base = t.textMuted.withValues(alpha: 0.10);
    final hi = t.textMuted.withValues(alpha: 0.20);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            begin: Alignment(-1 + 3 * _c.value - 1, 0),
            end: Alignment(3 * _c.value - 1, 0),
            colors: [base, hi, base],
          ),
        ),
      ),
    );
  }
}

/// Placeholder shimmer Bento lengkap saat menunggu snapshot Firestore pertama
/// agar tidak muncul kilatan angka `Rp 0` sebelum data cloud masuk.
class BentoSkeletonList extends StatelessWidget {
  const BentoSkeletonList({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      SkeletonBox(height: 168, radius: AppTokens.radiusHero),
      SizedBox(height: AppTokens.bentoGap),
      Row(
        children: [
          Expanded(child: SkeletonBox(height: 108)),
          SizedBox(width: AppTokens.bentoGap),
          Expanded(child: SkeletonBox(height: 108)),
        ],
      ),
      SizedBox(height: AppTokens.bentoGap),
      SkeletonBox(height: 148),
    ],
  );
}

/// Animasi loading halus (3 titik Emerald berdenyut berurutan) untuk lazy loading.
class AkarLoadingIndicator extends StatefulWidget {
  const AkarLoadingIndicator({super.key, this.label});
  final String? label;

  @override
  State<AkarLoadingIndicator> createState() => _AkarLoadingIndicatorState();
}

class _AkarLoadingIndicatorState extends State<AkarLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Builder(
                    builder: (_) {
                      final phase = (_c.value + i * 0.22) % 1.0;
                      final wave = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
                      return Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: AppTokens.brandEmerald.withValues(
                            alpha: 0.25 + 0.75 * wave,
                          ),
                          shape: BoxShape.circle,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          if (widget.label != null) ...[
            const SizedBox(width: 8),
            Text(
              widget.label!,
              style: TextStyle(color: t.textMuted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

/// Empty state: ikon minimalis + 1 kalimat panduan + 1–2 tombol CTA cepat.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    required this.ctaLabel,
    required this.onCta,
    this.secondaryCtaLabel,
    this.onSecondaryCta,
  });

  final IconData icon;
  final String message;
  final String ctaLabel;
  final VoidCallback onCta;
  final String? secondaryCtaLabel;
  final VoidCallback? onSecondaryCta;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.all(AppTokens.space6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTokens.brandEmerald.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppTokens.brandEmerald, size: 28),
          ),
          const SizedBox(height: AppTokens.space3),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: t.textMuted),
          ),
          const SizedBox(height: AppTokens.space3),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(onPressed: onCta, child: Text(ctaLabel)),
              if (secondaryCtaLabel != null && onSecondaryCta != null)
                OutlinedButton(
                  onPressed: onSecondaryCta,
                  child: Text(secondaryCtaLabel!),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Banner error halus + tombol Coba Lagi.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _Banner(
    color: AppTokens.semanticRose,
    icon: Icons.error_outline,
    message: message,
    action: TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
  );
}

/// Banner peringatan kuning (mis. saldo belum cocok).
class WarningBanner extends StatelessWidget {
  const WarningBanner({super.key, required this.message, this.action});
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => _Banner(
    color: AppTokens.semanticAmber,
    icon: AkarIcons.warning,
    message: message,
    action: action,
  );
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.color,
    required this.icon,
    required this.message,
    this.action,
  });
  final Color color;
  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(message, style: Theme.of(context).textTheme.bodySmall),
        ),
        ?action,
      ],
    ),
  );
}
