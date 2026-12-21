import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Mera Counter motion: friendly clay scene, soft scroll reveal.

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

/// A brass jack socket with a radial sheen and a dark centre hole.
class BrassJack extends StatelessWidget {
  const BrassJack({super.key, this.size = 34, this.live = true});
  final double size;
  final bool live;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [AppColors.brassLight, AppColors.brass, Color(0xFF7A5C22)],
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 6,
              offset: const Offset(0, 3)),
          if (live)
            BoxShadow(
                color: AppColors.lamp.withValues(alpha: 0.35), blurRadius: 12),
        ],
      ),
      child: Center(
        child: Container(
          width: size * 0.42,
          height: size * 0.42,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.bakelite,
          ),
        ),
      ),
    );
  }
}

/// Amber signal lamp; [alarm] turns it signal-red and blinking.
class SignalLamp extends StatefulWidget {
  const SignalLamp({super.key, this.size = 13, this.alarm = false});
  final double size;
  final bool alarm;
  @override
  State<SignalLamp> createState() => _SignalLampState();
}

class _SignalLampState extends State<SignalLamp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.alarm ? AppColors.signalRed : AppColors.lamp;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final glow = widget.alarm ? 0.25 + 0.75 * _c.value : 0.85;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.35 + 0.65 * glow),
            boxShadow: [
              BoxShadow(
                  color: color.withValues(alpha: 0.8 * glow), blurRadius: 12)
            ],
          ),
        );
      },
    );
  }
}

/// The switchboard itself: rows of brass jacks and lamps with sagging
/// signal-red cables swaying between them. [intensity] > 1 makes the
/// cables glow and sway faster — an answer travelling down the line.
class CounterScene extends StatefulWidget {
  const CounterScene({super.key, this.height = 170, this.intensity = 1});
  final double height;
  final double intensity;
  @override
  State<CounterScene> createState() => _CounterSceneState();
}

class _CounterSceneState extends State<CounterScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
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
        builder: (context, _) => CustomPaint(
          painter:
              _BoardPainter(t: _controller.value, intensity: widget.intensity),
        ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({required this.t, required this.intensity});
  final double t;
  final double intensity;
  @override
  void paint(Canvas canvas, Size size) {
    final bob = math.sin(t * math.pi * 2) * 3 * intensity;
    // sun + cloud
    canvas.drawCircle(Offset(size.width * 0.86, 34 + bob), 20,
        Paint()..color = AppColors.mango);
    final cloud = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(size.width * 0.12, 36 - bob), 18, cloud);
    canvas.drawCircle(Offset(size.width * 0.17, 30 - bob), 24, cloud);
    canvas.drawCircle(Offset(size.width * 0.22, 38 - bob), 16, cloud);
    // building
    final bx = size.width * 0.30,
        bw = size.width * 0.40,
        by = size.height * 0.30,
        bh = size.height * 0.42;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(bx, by, bw, bh), const Radius.circular(14)),
        Paint()..color = const Color(0xFFFFE8C2));
    final roof = Path()
      ..moveTo(bx - 12, by + 4)
      ..lineTo(bx + bw / 2, by - size.height * 0.20)
      ..lineTo(bx + bw + 12, by + 4)
      ..close();
    canvas.drawPath(roof, Paint()..color = AppColors.tomato);
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(bx + 16 + i * (bw - 44) / 2, by + 18, 24, 26),
              const Radius.circular(6)),
          Paint()..color = AppColors.skyDeep.withValues(alpha: 0.75));
    }
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(bx + bw / 2 - 15, by + bh - 42, 30, 42),
            const Radius.circular(10)),
        Paint()..color = AppColors.leaf);
    // counter
    final cy = size.height * 0.78;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * 0.18, cy, size.width * 0.64, 16),
            const Radius.circular(8)),
        Paint()..color = AppColors.mango);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * 0.22, cy + 16, size.width * 0.56,
                size.height * 0.14),
            const Radius.circular(10)),
        Paint()..color = Colors.white);
    canvas.drawCircle(Offset(size.width * 0.5, cy - 6 + bob), 9,
        Paint()..color = AppColors.tomato);
    // plants
    for (final x in [0.14, 0.86]) {
      canvas.drawCircle(
          Offset(size.width * x, cy + 8), 14, Paint()..color = AppColors.leaf);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(size.width * x - 10, cy + 16, 20, 18),
              const Radius.circular(5)),
          Paint()..color = AppColors.tomato);
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.t != t || old.intensity != intensity;
}

class HandsetPanel extends StatelessWidget {
  const HandsetPanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0009)
        ..rotateX(-0.045)
        ..rotateY(0.03),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.stroke, width: 1.5),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 24,
                offset: const Offset(0, 14)),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// Needle gauge (0..1) with brass rim — analytics the exchange way.
class NeedleGauge extends StatelessWidget {
  const NeedleGauge(
      {super.key, required this.value, required this.label, this.size = 118});
  final double value;
  final String label;
  final double size;
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutBack,
      builder: (context, v, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(size: Size(size, size * 0.62), painter: _GaugePainter(v)),
          Text('${(v * 100).round()}%', style: AppColors.plateLabel(size: 20)),
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.v);
  final double v;
  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * 0.92);
    final radius = size.width * 0.46;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    canvas.drawArc(
        rect,
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = AppColors.bakelite);
    canvas.drawArc(
        rect,
        math.pi,
        math.pi * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..color = AppColors.brass);
    for (var i = 0; i <= 4; i++) {
      final ang = math.pi + math.pi * i / 4;
      final p1 = centre + Offset(math.cos(ang), math.sin(ang)) * (radius - 12);
      final p2 = centre + Offset(math.cos(ang), math.sin(ang)) * (radius - 20);
      canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = AppColors.ivory.withValues(alpha: 0.7)
            ..strokeWidth = 2);
    }
    final ang = math.pi + math.pi * v;
    canvas.drawLine(
        centre,
        centre + Offset(math.cos(ang), math.sin(ang)) * (radius - 16),
        Paint()
          ..color = AppColors.signalRed
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(centre, 7, Paint()..color = AppColors.brass);
    canvas.drawCircle(centre, 3, Paint()..color = AppColors.bakelite);
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.v != v;
}

/// Punched brass-edged ticket — leads and waiting questions drop as these.
class PunchedTicket extends StatelessWidget {
  const PunchedTicket({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.brass, width: 1.6),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 5)),
        ],
      ),
      child: Stack(
        children: [
          Padding(padding: const EdgeInsets.all(14), child: child),
          const Positioned(
              left: -7,
              top: 22,
              child:
                  CircleAvatar(radius: 7, backgroundColor: AppColors.enamel)),
          const Positioned(
              right: -7,
              top: 22,
              child:
                  CircleAvatar(radius: 7, backgroundColor: AppColors.enamel)),
        ],
      ),
    );
  }
}

/// Three dots rippling like a signal wave — the bot typing indicator.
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
                        AppColors.brass,
                        AppColors.lamp,
                        lift,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.lamp.withValues(alpha: 0.45 * lift),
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

/// Lifts with a brass glow on hover (web), wrapped in ScrollReveal.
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
                color: AppColors.brass.withValues(alpha: _hovering ? 0.4 : 0.0),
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
                    color: AppColors.lamp.withValues(alpha: 0.4),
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
