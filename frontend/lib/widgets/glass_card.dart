import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Surface depth tier matching DELTA's 3-tier Liquid Glass architecture.
enum GlassTier {
  /// Tier 1: Shell chrome (sidebar, sticky header).
  chrome,

  /// Tier 2: Primary workspace panels and cards.
  panel,

  /// Tier 3: Elevated floating surfaces, KPI cards, chat bubbles, bottom bar.
  elevated,
}

/// A DELTA 3-tier Liquid Glass card matching native Android `GlassSurfaceDrawable`:
/// 4-layer fill gradient, diagonal sheen behind content, crisp specular rim,
/// outer hairline border, and soft elevation shadow — zero per-card `BackdropFilter`
/// overhead so scrollable dashboards run at 60–120fps.
class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final Color? backgroundColor;
  final bool showBorder;
  final GlassTier tier;
  final Color? semanticBorderColor;
  final double? borderRadius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.width,
    this.height,
    this.backgroundColor,
    this.showBorder = true,
    this.tier = GlassTier.panel,
    this.semanticBorderColor,
    this.borderRadius,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _hovered = false;
  Alignment _glintAlignment = Alignment.topLeft;

  void _updateGlint(PointerEvent event) {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;
    final size = renderBox.size;
    if (size.width <= 0 || size.height <= 0) return;
    final dx = ((event.localPosition.dx / size.width) * 2 - 1).clamp(-1.0, 1.0);
    final dy = ((event.localPosition.dy / size.height) * 2 - 1).clamp(-1.0, 1.0);
    setState(() {
      _glintAlignment = Alignment(dx, dy);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isElevated = widget.tier == GlassTier.elevated;
    final radius = BorderRadius.circular(widget.borderRadius ?? AppTheme.radiusLg);

    final Color borderColor = widget.semanticBorderColor ??
        (isDark
            ? Colors.white.withValues(alpha: isElevated ? 0.20 : 0.14)
            : Colors.white.withValues(alpha: 0.94));
    final double borderWidth = widget.semanticBorderColor != null ? 1.5 : 1.0;

    return RepaintBoundary(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        onHover: _updateGlint,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: AppTheme.cardShadow(context, elevated: isElevated),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                gradient: widget.backgroundColor == null
                    ? AppTheme.glassFillGradient(context, elevated: isElevated)
                    : null,
                borderRadius: radius,
                border: widget.showBorder
                    ? Border.all(color: borderColor, width: borderWidth)
                    : null,
              ),
              child: Stack(
                children: [
                  // Specular diagonal sheen strictly behind content (z-index 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            stops: const [0.0, 0.22, 0.46, 0.76, 1.0],
                            colors: isDark
                                ? const [
                                    Color(0x26FFFFFF),
                                    Color(0x0DFFFFFF),
                                    Color(0x00FFFFFF),
                                    Color(0x0AFFFFFF),
                                    Color(0x1AFFFFFF),
                                  ]
                                : const [
                                    Color(0xC2FFFFFF),
                                    Color(0x4DFFFFFF),
                                    Color(0x00FFFFFF),
                                    Color(0x24FFFFFF),
                                    Color(0x7AFFFFFF),
                                  ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Top inner specular rim highlight
                  Positioned(
                    top: 0,
                    left: 12,
                    right: 12,
                    height: 1.2,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(alpha: isDark ? 0.28 : 0.95),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Per-card cursor-following specular reflection (desktop hover only)
                  if (_hovered)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: _glintAlignment,
                              radius: 0.85,
                              colors: [
                                (isDark ? Colors.white : AppTheme.primary)
                                    .withValues(alpha: isDark ? 0.08 : 0.05),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Foreground content (above glass sheen)
                  Padding(
                    padding: widget.padding ?? const EdgeInsets.all(20),
                    child: widget.child,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
