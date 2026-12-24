import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/theme_service.dart';

/// Pure neutral QIU ambient backdrop with a restrained crimson radial glow.
///
/// Mirrors DELTA's zero-blue/zero-green canvas so translucent Liquid Glass
/// surfaces and specular rim highlights read with crisp depth.
/// Wrapped in [RepaintBoundary] so the gradient rasterizes once.
class LiquidAmbientBackdrop extends StatelessWidget {
  final Widget child;

  const LiquidAmbientBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(context)),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _AmbientGlowPainter(isDark: isDark),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientGlowPainter extends CustomPainter {
  final bool isDark;
  const _AmbientGlowPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final crimsonCenter = Offset(size.width * 0.88, size.height * 0.06);
    final crimsonRadius = (size.width * 0.65).clamp(260.0, 720.0);
    final crimsonPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.primary.withValues(alpha: isDark ? 0.14 : 0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.62],
      ).createShader(Rect.fromCircle(center: crimsonCenter, radius: crimsonRadius));
    canvas.drawRect(Offset.zero & size, crimsonPaint);

    final neutralCenter = Offset(size.width * 0.12, size.height * 0.84);
    final neutralRadius = (size.width * 0.58).clamp(240.0, 640.0);
    final neutralPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? Colors.white : AppTheme.qiuBlack)
              .withValues(alpha: isDark ? 0.04 : 0.06),
          Colors.transparent,
        ],
        stops: const [0.0, 0.60],
      ).createShader(Rect.fromCircle(center: neutralCenter, radius: neutralRadius));
    canvas.drawRect(Offset.zero & size, neutralPaint);
  }

  @override
  bool shouldRepaint(covariant _AmbientGlowPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

/// Tactile rubber-band press physics wrapper matching DELTA's `attachSquish()`.
class LiquidSquish extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final BorderRadius? borderRadius;

  const LiquidSquish({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.965,
    this.borderRadius,
  });

  @override
  State<LiquidSquish> createState() => _LiquidSquishState();
}

class _LiquidSquishState extends State<LiquidSquish> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool enabled = widget.onTap != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: (_pressed && !reduceMotion) ? widget.pressedScale : 1.0,
        duration: Duration(milliseconds: _pressed ? 110 : 280),
        curve: _pressed ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

/// DELTA 84x44px tap-and-drag Sun/Moon Liquid Glass theme switch.
///
/// Uses lightweight refractive radial gradients (zero offscreen `BackdropFilter`
/// saveLayers) for smooth 60–120fps drag physics on Android.
class LiquidThemeToggle extends StatefulWidget {
  const LiquidThemeToggle({super.key});

  @override
  State<LiquidThemeToggle> createState() => _LiquidThemeToggleState();
}

class _LiquidThemeToggleState extends State<LiquidThemeToggle> {
  static const double _trackWidth = 84;
  static const double _trackHeight = 44;
  static const double _thumbSize = 36;
  static const double _travel = _trackWidth - _thumbSize - 8; // 40px

  double _complete = 0.0;
  double _velocityDelta = 0.0;
  bool _active = false;
  bool _dragging = false;
  double _dragStartComplete = 0.0;
  double _dragAccumulatedDx = 0.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_active) {
      _complete = ThemeService.instance.isDark(context) ? 1.0 : 0.0;
    }
  }

  void _commitDark(bool nextDark) {
    setState(() {
      _complete = nextDark ? 1.0 : 0.0;
      _velocityDelta = 0.0;
      _active = false;
      _dragging = false;
    });
    ThemeService.instance.setDarkMode(nextDark);
  }

  void _handleTap() {
    final bool isDark = ThemeService.instance.isDark(context);
    _commitDark(!isDark);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeService.instance,
      builder: (context, _) {
        final bool isDark = ThemeService.instance.isDark(context);
        final double progress = _active ? _complete : (isDark ? 1.0 : 0.0);
        final bool reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

        final Color trackOff = isDark ? const Color(0xFF3A3A40) : AppTheme.borderLight;
        final Color trackColor = Color.lerp(trackOff, AppTheme.primary, progress)!;

        final double scaleX = (_active && !reduceMotion)
            ? (1.24 + (_velocityDelta * 0.02)).clamp(1.0, 1.48)
            : 1.0;
        final double scaleY = (_active && !reduceMotion)
            ? (1.24 - (_velocityDelta * 0.018)).clamp(0.95, 1.24)
            : 1.0;

        return Semantics(
          toggled: isDark,
          button: true,
          label: isDark ? 'Dark mode (switch to light)' : 'Light mode (switch to dark)',
          child: Tooltip(
            message: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            child: FocusableActionDetector(
              shortcuts: const <ShortcutActivator, Intent>{
                SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
              },
              actions: <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    _handleTap();
                    return null;
                  },
                ),
              },
              child: MouseRegion(
                cursor: _active ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _handleTap,
                  onHorizontalDragStart: (_) {
                    setState(() {
                      _active = true;
                      _dragging = false;
                      _dragStartComplete = isDark ? 1.0 : 0.0;
                      _complete = _dragStartComplete;
                      _dragAccumulatedDx = 0.0;
                      _velocityDelta = 0.0;
                    });
                  },
                  onHorizontalDragUpdate: (details) {
                    _dragAccumulatedDx += details.delta.dx;
                    if (_dragAccumulatedDx.abs() > 4) _dragging = true;
                    final next = (_dragStartComplete + (_dragAccumulatedDx / _travel))
                        .clamp(0.0, 1.0);
                    setState(() {
                      _complete = next;
                      _velocityDelta = details.delta.dx.abs().clamp(0.0, 12.0);
                    });
                  },
                  onHorizontalDragEnd: (_) {
                    if (!_dragging) {
                      _commitDark(!isDark);
                    } else {
                      _commitDark(_complete >= 0.5);
                    }
                  },
                  onHorizontalDragCancel: () {
                    setState(() {
                      _active = false;
                      _dragging = false;
                      _velocityDelta = 0.0;
                      _complete = isDark ? 1.0 : 0.0;
                    });
                  },
                  child: SizedBox(
                    width: _trackWidth,
                    height: _trackHeight,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        AnimatedContainer(
                          duration: Duration(milliseconds: _active ? 60 : 220),
                          width: _trackWidth,
                          height: _trackHeight,
                          decoration: BoxDecoration(
                            color: trackColor,
                            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : AppTheme.qiuBlack.withValues(alpha: 0.08),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 11),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Icon(
                                  Icons.wb_sunny_rounded,
                                  size: 16,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                                Icon(
                                  Icons.nightlight_round,
                                  size: 15,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: Duration(milliseconds: _active ? 60 : 340),
                          curve: _active ? Curves.easeOut : Curves.elasticOut,
                          left: 4 + (progress * _travel),
                          top: 4,
                          child: AnimatedContainer(
                            duration: Duration(milliseconds: _active ? 110 : 220),
                            width: _thumbSize,
                            height: _thumbSize,
                            transformAlignment: Alignment.center,
                            transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _active ? null : Colors.white,
                              gradient: _active
                                  ? RadialGradient(
                                      center: const Alignment(-0.3, -0.35),
                                      radius: 0.95,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.88),
                                        Colors.white.withValues(alpha: 0.44),
                                        Colors.white.withValues(alpha: 0.62),
                                      ],
                                    )
                                  : null,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: _active ? 0.95 : 1.0),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: _active ? 0.24 : 0.16),
                                  blurRadius: _active ? 14 : 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                progress >= 0.5
                                    ? Icons.nightlight_round
                                    : Icons.wb_sunny_rounded,
                                size: 17,
                                color: progress >= 0.5
                                    ? AppTheme.primary
                                    : const Color(0xFFD97706),
                              ),
                            ),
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
      },
    );
  }
}

/// Tab descriptor for [LiquidBottomNavBar].
class LiquidNavItem {
  final Key? key;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isAccentAction;

  const LiquidNavItem({
    this.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.isAccentAction = false,
  });
}

/// Draggable water-drop Liquid Glass bottom navigation bar matching DELTA's
/// `.mobile-bottom-pill` and native `LiquidNavContainer`.
///
/// Users can **tap** any tab or **drag** the refractive crimson glass pill
/// horizontally across tabs with velocity stretch and elastic spring snap.
class LiquidBottomNavBar extends StatefulWidget {
  final List<LiquidNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const LiquidBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
  });

  @override
  State<LiquidBottomNavBar> createState() => _LiquidBottomNavBarState();
}

class _LiquidBottomNavBarState extends State<LiquidBottomNavBar> {
  static const double _barHorizontalPadding = 10;
  static const double _barVerticalPadding = 8;

  bool _dragging = false;
  double _dragPillCenterX = 0.0;
  double _velocityDelta = 0.0;
  int _hoverIndex = 0;

  @override
  void initState() {
    super.initState();
    _hoverIndex = widget.currentIndex;
  }

  @override
  void didUpdateWidget(covariant LiquidBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && oldWidget.currentIndex != widget.currentIndex) {
      _hoverIndex = widget.currentIndex;
    }
  }

  int _indexForX(double localX, double trackWidth) {
    final int count = widget.items.length;
    if (count == 0 || trackWidth <= 0) return 0;
    final double itemWidth = trackWidth / count;
    return (localX / itemWidth).floor().clamp(0, count - 1);
  }

  double _clampCenterX(double x, double itemWidth, double trackWidth) {
    final double minX = itemWidth / 2;
    final double maxX = trackWidth - itemWidth / 2;
    return x.clamp(minX, maxX);
  }

  void _onDragStart(DragStartDetails details, double itemWidth, double trackWidth) {
    final double startX = _clampCenterX(details.localPosition.dx, itemWidth, trackWidth);
    final int idx = _indexForX(startX, trackWidth);
    HapticFeedback.selectionClick();
    setState(() {
      _dragging = true;
      _dragPillCenterX = startX;
      _velocityDelta = 0.0;
      _hoverIndex = idx;
    });
  }

  void _onDragUpdate(DragUpdateDetails details, double itemWidth, double trackWidth) {
    final double nextX = _clampCenterX(details.localPosition.dx, itemWidth, trackWidth);
    final int idx = _indexForX(nextX, trackWidth);
    if (idx != _hoverIndex) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _dragPillCenterX = nextX;
      _velocityDelta = details.delta.dx.abs().clamp(0.0, 14.0);
      _hoverIndex = idx;
    });
  }

  void _onDragEnd(DragEndDetails details, double itemWidth, double trackWidth) {
    final int target = _hoverIndex.clamp(0, widget.items.length - 1);
    setState(() {
      _dragging = false;
      _velocityDelta = 0.0;
    });
    if (target != widget.currentIndex) {
      widget.onSelect(target);
    }
  }

  void _onDragCancel() {
    setState(() {
      _dragging = false;
      _velocityDelta = 0.0;
      _hoverIndex = widget.currentIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final cs = Theme.of(context).colorScheme;
    final int count = widget.items.length;

    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          // Single lightweight blur on fixed bottom chrome (never inside scroll lists)
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              gradient: AppTheme.glassFillGradient(context, elevated: true),
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : cs.outline,
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _barHorizontalPadding,
                  vertical: _barVerticalPadding,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double trackWidth = constraints.maxWidth;
                    final double itemWidth = count > 0 ? trackWidth / count : trackWidth;
                    final double activeCenterX = _dragging
                        ? _dragPillCenterX
                        : (widget.currentIndex + 0.5) * itemWidth;
                    final double pillWidth = (itemWidth - 6).clamp(44.0, 120.0);
                    const double pillHeight = 58.0;
                    final double pillLeft = (activeCenterX - pillWidth / 2)
                        .clamp(0.0, (trackWidth - pillWidth).clamp(0.0, trackWidth));

                    final double scaleX = (_dragging && !reduceMotion)
                        ? (1.08 + _velocityDelta * 0.015).clamp(1.0, 1.28)
                        : 1.0;
                    final double scaleY = (_dragging && !reduceMotion)
                        ? (1.08 - _velocityDelta * 0.008).clamp(0.96, 1.10)
                        : 1.0;
                    final int displayActiveIndex =
                        _dragging ? _hoverIndex : widget.currentIndex;

                    return GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragStart: (d) => _onDragStart(d, itemWidth, trackWidth),
                      onHorizontalDragUpdate: (d) => _onDragUpdate(d, itemWidth, trackWidth),
                      onHorizontalDragEnd: (d) => _onDragEnd(d, itemWidth, trackWidth),
                      onHorizontalDragCancel: _onDragCancel,
                      child: SizedBox(
                        height: 62,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.centerLeft,
                          children: [
                            // Single draggable refractive crimson water-drop pill
                            AnimatedPositioned(
                              duration: Duration(milliseconds: _dragging ? 0 : 320),
                              curve: Curves.elasticOut,
                              left: pillLeft,
                              top: 2,
                              width: pillWidth,
                              height: pillHeight,
                              child: IgnorePointer(
                                child: AnimatedContainer(
                                  duration: Duration(milliseconds: _dragging ? 80 : 220),
                                  transformAlignment: Alignment.center,
                                  transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                                    gradient: _dragging
                                        ? RadialGradient(
                                            center: const Alignment(0.0, -0.45),
                                            radius: 1.1,
                                            colors: isDark
                                                ? [
                                                    Colors.white.withValues(alpha: 0.34),
                                                    AppTheme.primary.withValues(alpha: 0.42),
                                                    AppTheme.primary.withValues(alpha: 0.24),
                                                  ]
                                                : [
                                                    Colors.white.withValues(alpha: 0.92),
                                                    AppTheme.primary.withValues(alpha: 0.26),
                                                    AppTheme.primary.withValues(alpha: 0.14),
                                                  ],
                                          )
                                        : AppTheme.accentGlassGradient(context),
                                    border: Border.all(
                                      color: _dragging
                                          ? (isDark
                                              ? Colors.white.withValues(alpha: 0.65)
                                              : AppTheme.primary.withValues(alpha: 0.55))
                                          : AppTheme.primary
                                              .withValues(alpha: isDark ? 0.42 : 0.36),
                                      width: _dragging ? 1.4 : 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primary.withValues(
                                          alpha: _dragging
                                              ? (isDark ? 0.38 : 0.26)
                                              : (isDark ? 0.22 : 0.14),
                                        ),
                                        blurRadius: _dragging ? 18 : 12,
                                        offset: Offset(0, _dragging ? 5 : 3),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // Foreground tab icons and labels
                            Row(
                              children: List.generate(count, (idx) {
                                final item = widget.items[idx];
                                final bool isActive = displayActiveIndex == idx;
                                return Expanded(
                                  child: GestureDetector(
                                    key: item.key,
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      if (idx != widget.currentIndex) {
                                        HapticFeedback.selectionClick();
                                        widget.onSelect(idx);
                                      }
                                    },
                                    child: Semantics(
                                      selected: isActive,
                                      button: true,
                                      label: item.label,
                                      child: SizedBox(
                                        height: 62,
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            if (item.isAccentAction)
                                              AnimatedScale(
                                                scale: isActive ? 1.08 : 1.0,
                                                duration: const Duration(milliseconds: 220),
                                                curve: Curves.elasticOut,
                                                child: Container(
                                                  width: 34,
                                                  height: 34,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    gradient: AppTheme.primaryGradient(context),
                                                    border: Border.all(
                                                      color: Colors.white.withValues(alpha: 0.36),
                                                      width: 1,
                                                    ),
                                                    boxShadow: AppTheme.primaryShadow(context),
                                                  ),
                                                  child: Icon(
                                                    isActive ? item.activeIcon : item.icon,
                                                    color: Colors.white,
                                                    size: 18,
                                                  ),
                                                ),
                                              )
                                            else
                                              Icon(
                                                isActive ? item.activeIcon : item.icon,
                                                size: 22,
                                                color: isActive
                                                    ? AppTheme.brandOnSoft(context)
                                                    : cs.onSurfaceVariant,
                                              ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: isActive
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isActive
                                                    ? AppTheme.brandOnSoft(context)
                                                    : cs.onSurfaceVariant,
                                                letterSpacing: 0.1,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// DELTA scrolling title marquee hero (`workspace-marquee`) inside a Tier-2 Liquid Glass card.
///
/// Uses lightweight 4-layer glass rendering with a [RepaintBoundary] around the
/// scrolling watermark so continuous animation never triggers expensive blur passes.
class LiquidMarqueeHero extends StatefulWidget {
  final String title;
  final String marqueeText;
  final String? subtitle;
  final Widget? trailing;

  const LiquidMarqueeHero({
    super.key,
    required this.title,
    required this.marqueeText,
    this.subtitle,
    this.trailing,
  });

  @override
  State<LiquidMarqueeHero> createState() => _LiquidMarqueeHeroState();
}

class _LiquidMarqueeHeroState extends State<LiquidMarqueeHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final radius = BorderRadius.circular(AppTheme.radiusLg);

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.glassFillGradient(context),
          borderRadius: radius,
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.16)
                : Colors.white.withValues(alpha: 0.94),
          ),
          boxShadow: AppTheme.cardShadow(context),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              // Isolated scrolling marquee watermark strictly behind foreground text
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            final double shift =
                                reduceMotion ? 0.0 : -_controller.value * 420.0;
                            return Transform.translate(
                              offset: Offset(shift, 0),
                              child: child,
                            );
                          },
                          child: Text(
                            List.filled(6, '${widget.marqueeText.toUpperCase()}  ·  ').join(),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.visible,
                            style: TextStyle(
                              fontSize: 54,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3.5,
                              color: (isDark ? Colors.white : AppTheme.qiuBlack)
                                  .withValues(alpha: isDark ? 0.045 : 0.04),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.45),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              height: 1.15,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (widget.subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              widget.subtitle!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (widget.trailing != null) ...[
                      const SizedBox(width: 12),
                      widget.trailing!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating circular Tier-3 Liquid Glass Back-to-top button (46x46px).
class LiquidBackToTopButton extends StatelessWidget {
  final VoidCallback onPressed;

  const LiquidBackToTopButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: Tooltip(
        message: 'Back to top',
        child: LiquidSquish(
          onTap: onPressed,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.glassFillGradient(context, elevated: true),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.95),
              ),
              boxShadow: AppTheme.cardShadow(context, elevated: true),
            ),
            child: const Icon(
              Icons.keyboard_arrow_up_rounded,
              color: AppTheme.primary,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
