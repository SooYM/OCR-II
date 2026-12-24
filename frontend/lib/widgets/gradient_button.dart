import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'liquid_glass.dart';

/// A glossy QIU Passion Red Liquid Glass primary CTA button with specular top glaze,
/// tactile spring squish press physics, and clean disabled state.
class GradientButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isSmall;
  final bool isDanger;

  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.isSmall = false,
    this.isDanger = false,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isDisabled = widget.isLoading || widget.onPressed == null;
    final radius = BorderRadius.circular(AppTheme.radiusMd);
    final double minHeight =
        widget.isSmall ? AppTheme.compactControlHeight : AppTheme.controlHeight;

    final Gradient? bgGradient = isDisabled
        ? null
        : widget.isDanger
            ? AppTheme.dangerGradient(context)
            : (_isHovered
                ? AppTheme.primaryHoverGradient(context)
                : AppTheme.primaryGradient(context));

    final Color disabledBg =
        isDark ? const Color(0xFF2B2729) : const Color(0xFFE4E4E7);
    final Color fgColor = isDisabled
        ? (isDark ? AppTheme.textTertiaryDark : AppTheme.textTertiaryLight)
        : AppTheme.qiuWhite;

    return MouseRegion(
      cursor: isDisabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: LiquidSquish(
        onTap: isDisabled ? null : widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: BoxConstraints(minHeight: minHeight),
          decoration: BoxDecoration(
            color: isDisabled ? disabledBg : null,
            gradient: bgGradient,
            borderRadius: radius,
            border: Border.all(
              color: isDisabled
                  ? Theme.of(context).colorScheme.outline
                  : Colors.white.withValues(alpha: 0.24),
              width: 1,
            ),
            boxShadow: isDisabled
                ? const []
                : (_isHovered
                    ? AppTheme.primaryShadow(context)
                    : [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: isDark ? 0.24 : 0.16),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ]),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Top-half specular glass glaze behind label
                if (!isDisabled)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.48, 0.55, 1.0],
                            colors: [
                              Colors.white.withValues(alpha: 0.30),
                              Colors.white.withValues(alpha: 0.06),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.08),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isSmall ? 16 : 24,
                    vertical: widget.isSmall ? 10 : 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.isLoading)
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: fgColor.withValues(alpha: 0.9),
                          ),
                        )
                      else ...[
                        if (widget.icon != null) ...[
                          Icon(widget.icon, size: widget.isSmall ? 16 : 20, color: fgColor),
                          SizedBox(width: widget.isSmall ? 6 : 10),
                        ],
                        Text(
                          widget.label,
                          style: TextStyle(
                            fontSize: widget.isSmall ? 13 : 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.1,
                            color: fgColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
