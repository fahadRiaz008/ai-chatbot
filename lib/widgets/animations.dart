import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// BotStudio motion: emerald glass depth, soft scroll reveal.

/// Portfolio-style soft scroll reveal: hidden until it scrolls into
/// view, then glides up with a fade (56px rise, easeOutCubic) — the
/// same soft scroll animation as Fahad's portfolio. Standing rule:
/// every web app in this series uses this on cards and sections.
class ScrollReveal extends StatefulWidget {
  const ScrollReveal({super.key, required this.child, this.rise = 56});

  final Widget child;
  final double rise;

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  ScrollPosition? _position;
  bool _revealed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_check);
      _position = position;
      _position?.addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_revealed || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final viewport = MediaQuery.sizeOf(context).height;
    if (top < viewport * 0.94) {
      _revealed = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.rise * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Fades and slides its child in, optionally after [delay] — use
/// increasing delays on siblings for a staggered entrance.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 18),
  });

  final Widget child;
  final Duration delay;
  final Offset offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(
              widget.offset.dx * (1 - t),
              widget.offset.dy * (1 - t),
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// BotStudio mark: emerald rounded square with an amber glass
/// chat bubble — the app icon, drawn in Flutter.
class BotMark extends StatelessWidget {
  const BotMark({super.key, this.size = 42});
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(size * 0.30),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: size * 0.58,
          height: size * 0.46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.amberLight, AppColors.amber],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(size * 0.23),
              topRight: Radius.circular(size * 0.23),
              bottomLeft: Radius.circular(size * 0.23),
              bottomRight: Radius.circular(size * 0.06),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) SizedBox(width: size * 0.07),
                Container(
                  width: size * 0.075,
                  height: size * 0.075,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFFF6E0),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Live status dot; [alarm] turns it rust and gently pulsing.
class LiveDot extends StatefulWidget {
  const LiveDot({super.key, this.size = 11, this.alarm = false});
  final double size;
  final bool alarm;
  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.alarm ? AppColors.rust : AppColors.mint;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final glow = widget.alarm ? 0.35 + 0.65 * _c.value : 0.8;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                  color: color.withValues(alpha: 0.55 * glow),
                  blurRadius: 10,
                  spreadRadius: 2),
            ],
          ),
        );
      },
    );
  }
}

/// Signature glass scene: layered emerald/amber glass rings and a
/// floating amber chat bubble with Matrix4 tilt and slow drift.
/// [intensity] > 1 speeds the drift (bot is typing/thinking).
class GlassScene extends StatefulWidget {
  const GlassScene({super.key, this.height = 190, this.intensity = 1});
  final double height;
  final double intensity;
  @override
  State<GlassScene> createState() => _GlassSceneState();
}

class _GlassSceneState extends State<GlassScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final drift = math.sin(t * math.pi * 2) * 5 * widget.intensity;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0008)
              ..rotateX(-0.05)
              ..rotateY(0.06 + math.sin(t * math.pi * 2) * 0.02),
            child: CustomPaint(
              painter: _GlassPainter(t: t, drift: drift),
              size: Size.infinite,
            ),
          );
        },
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  _GlassPainter({required this.t, required this.drift});
  final double t;
  final double drift;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Soft ivory light pool, top right.
    canvas.drawCircle(
      Offset(w * 0.82, h * 0.10),
      h * 0.55,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.white.withValues(alpha: 0.20),
          Colors.white.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(
            center: Offset(w * 0.82, h * 0.10), radius: h * 0.55)),
    );
    // Glass rings (emerald / amber strokes, translucent fill).
    void ring(Offset c, double r, Color color, double width) {
      canvas.drawCircle(c, r, Paint()..color = color.withValues(alpha: 0.10));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color.withValues(alpha: 0.55),
      );
      // Specular arc.
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -2.4,
        1.1,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.75),
      );
    }

    ring(Offset(w * 0.70, h * 0.52 + drift), h * 0.34, AppColors.amberLight, 7);
    ring(Offset(w * 0.86, h * 0.30 - drift), h * 0.17, Colors.white, 5);
    ring(Offset(w * 0.55, h * 0.78 - drift * 0.6), h * 0.13,
        AppColors.amberLight, 4);

    // Floating amber glass chat bubble.
    final bw = math.min(w * 0.34, 190.0);
    final bh = bw * 0.68;
    final bx = w * 0.70 - bw / 2;
    final by = h * 0.52 - bh / 2 + drift;
    final bubble = RRect.fromRectAndCorners(
      Rect.fromLTWH(bx, by, bw, bh),
      topLeft: Radius.circular(bh * 0.5),
      topRight: Radius.circular(bh * 0.5),
      bottomLeft: Radius.circular(bh * 0.5),
      bottomRight: Radius.circular(bh * 0.14),
    );
    canvas.drawRRect(
      bubble.shift(const Offset(0, 12)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawRRect(
      bubble,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF6D48A), AppColors.amberLight, AppColors.amber],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(bx, by, bw, bh)),
    );
    // Glass sheen.
    canvas.save();
    canvas.clipRRect(bubble);
    canvas.drawOval(
      Rect.fromLTWH(bx - bw * 0.1, by - bh * 0.55, bw * 0.95, bh * 0.75),
      Paint()..color = Colors.white.withValues(alpha: 0.38),
    );
    canvas.restore();
    canvas.drawRRect(
      bubble,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.65),
    );
    // Typing dots.
    for (var i = 0; i < 3; i++) {
      final lift = math.sin(t * math.pi * 2 - i * 0.9) * 2.5;
      canvas.drawCircle(
        Offset(bx + bw * (0.36 + i * 0.14), by + bh * 0.52 + lift),
        bh * 0.055,
        Paint()..color = const Color(0xFFFFF6E0),
      );
    }
    // Small glass orbs.
    for (final (x, y, r) in [
      (0.48, 0.24, 0.045),
      (0.92, 0.68, 0.06),
      (0.60, 0.14, 0.03),
    ]) {
      final c = Offset(w * x, h * y - drift * 0.7);
      canvas.drawCircle(
        c,
        h * r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: [
              Colors.white.withValues(alpha: 0.9),
              AppColors.amberLight.withValues(alpha: 0.35),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: h * r)),
      );
    }
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.t != t || old.drift != drift;
}

/// Premium ring gauge (0..1): emerald arc, amber tip, serif value.
class RingGauge extends StatelessWidget {
  const RingGauge(
      {super.key, required this.value, required this.label, this.size = 118});
  final double value;
  final String label;
  final double size;
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(size: Size(size, size), painter: _RingPainter(v)),
                Text('${(v * 100).round()}%',
                    style: AppColors.display(size: size * 0.24)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v);
  final double v;
  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..color = AppColors.emeraldSoft);
    canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..shader = const SweepGradient(
            colors: [AppColors.emerald, AppColors.amber],
          ).createShader(rect));
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v;
}

/// Clean teach-the-bot card: ivory surface, amber edge, soft shadow.
class TeachCard extends StatelessWidget {
  const TeachCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.stroke),
        boxShadow: AppColors.softShadow,
      ),
      child: child,
    );
  }
}

/// Three dots rippling — the bot typing indicator.
class TypingWave extends StatefulWidget {
  const TypingWave({super.key});

  @override
  State<TypingWave> createState() => _TypingWaveState();
}

class _TypingWaveState extends State<TypingWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Builder(builder: (context) {
                final wave =
                    math.sin((_controller.value * math.pi * 2) - i * 0.9);
                final lift = (wave + 1) / 2;
                return Transform.translate(
                  offset: Offset(0, -4 * lift),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.lerp(
                        AppColors.emerald,
                        AppColors.amber,
                        lift,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.amber.withValues(alpha: 0.45 * lift),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        );
      },
    );
  }
}

/// Chat bubbles morph in: scale + slide with a soft spring overshoot.
class MessageMorph extends StatelessWidget {
  const MessageMorph({super.key, required this.child, required this.fromBot});

  final Widget child;
  final bool fromBot;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (context, t, child) {
        final clamped = t.clamp(0.0, 1.0);
        return Opacity(
          opacity: clamped,
          child: Transform.translate(
            offset: Offset(
                (fromBot ? -14 : 14) * (1 - clamped), 10 * (1 - clamped)),
            child: Transform.scale(
              scale: 0.92 + 0.08 * t,
              alignment: fromBot ? Alignment.bottomLeft : Alignment.bottomRight,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Lifts with an emerald glow on hover (web), wrapped in ScrollReveal.
class HoverLift extends StatefulWidget {
  const HoverLift({super.key, required this.child, this.borderRadius = 20});

  final Widget child;
  final double borderRadius;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return ScrollReveal(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _hovering ? -5 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color:
                    AppColors.emerald.withValues(alpha: _hovering ? 0.28 : 0.0),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Counts a number up with easeOutCubic when it appears/changes.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.format,
    this.style,
  });

  final double value;
  final String Function(double) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => Text(format(animated), style: style),
    );
  }
}

/// Gradient progress bar that animates to its value.
class AnimatedGradientBar extends StatelessWidget {
  const AnimatedGradientBar({
    super.key,
    required this.value,
    this.height = 10,
  });

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) {
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: AppColors.bgDeep,
            borderRadius: BorderRadius.circular(999),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: animated,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.accentGradient,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.amber.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
