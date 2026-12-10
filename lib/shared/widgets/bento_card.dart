import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../i18n/app_text.dart';

/// Kartu solid Bento (tanpa blur) dengan border 1px (DESIGN.md §1).
class BentoCard extends StatelessWidget {
  const BentoCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.all(AppTokens.space4),
    this.accent,
    this.radius = AppTokens.radiusBento,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Warna border semantik opsional (Amber/Rose).
  final Color? accent;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final br = BorderRadius.circular(radius);
    final content = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null || trailing != null) ...[
            Row(
              children: [
                if (title != null)
                  Expanded(
                    child: Text(
                      title!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: t.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ?trailing,
              ],
            ),
            const SizedBox(height: AppTokens.space2),
          ],
          child,
        ],
      ),
    );
    return Material(
      color: t.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: br,
        side: BorderSide(
          color: accent?.withValues(alpha: 0.45) ?? t.borderSubtle,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
