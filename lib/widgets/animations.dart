import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Signature "Switchboard" motion system for this app.
///
/// A vintage telephone exchange, not a generic AI theme: each bot is
/// a line on an enamel board with a brass jack and amber lamp,
/// knowledge plugs in on sagging signal-red cables that sway with
/// spring physics and glow when an answer travels down the line,
/// leads drop as punched tickets and analytics read on needle
/// gauges. Plus the portfolio soft scroll reveal (fade + 56px rise,
/// easeOutCubic) on cards and sections.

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
class SwitchboardBoard extends StatefulWidget {
  const SwitchboardBoard({super.key, this.height = 170, this.intensity = 1});
  final double height;
  final double intensity;
  @override
  State<SwitchboardBoard> createState() => _SwitchboardBoardState();
}

class _SwitchboardBoardState extends State<SwitchboardBoard>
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

  // Jack grid: 5 columns x 2 rows (fractions of size).
  static const _cols = [0.10, 0.30, 0.50, 0.70, 0.90];
  static const _rows = [0.24, 0.72];
  // Cable runs: (colA,rowA) -> (colB,rowB), knowledge into a line.
  static const _cables = <(int, int, int, int)>[
    (0, 0, 2, 1),
    (1, 0, 3, 1),
    (4, 0, 2, 1),
    (0, 1, 3, 0),
  ];

  Offset _jack(Size s, int c, int r) =>
      Offset(_cols[c] * s.width, _rows[r] * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    // Cables first, under the jacks: quadratic sag + spring sway.
    for (var i = 0; i < _cables.length; i++) {
      final (ca, ra, cb, rb) = _cables[i];
      final from = _jack(size, ca, ra);
      final to = _jack(size, cb, rb);
      final sway = math.sin(t * math.pi * 2 * intensity + i * 1.9) *
          7 *
          intensity.clamp(0.6, 2.0);
      final sag = 26 + (to.dx - from.dx).abs() * 0.16;
      final mid =
          Offset((from.dx + to.dx) / 2 + sway, math.max(from.dy, to.dy) + sag);
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy);
      final hot = intensity > 1.2;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = hot ? 6 : 4.5
          ..strokeCap = StrokeCap.round
          ..color = AppColors.signalRed.withValues(alpha: hot ? 0.95 : 0.8)
          ..maskFilter =
              hot ? const MaskFilter.blur(BlurStyle.normal, 5) : null,
      );
      // A bright pulse travelling down the cable when answering.
      if (hot) {
        final phase = (t * 2.2 + i * 0.3) % 1.0;
        final metric = path.computeMetrics().first;
        final pos = metric.getTangentForOffset(metric.length * phase)?.position;
        if (pos != null) {
          canvas.drawCircle(
              pos,
              4.5,
              Paint()
                ..color = AppColors.lamp
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
        }
      }
    }
    // Jacks + lamps.
    for (var r = 0; r < _rows.length; r++) {
      for (var c = 0; c < _cols.length; c++) {
        final centre = _jack(size, c, r);
        final radius = math.min(size.width, size.height) * 0.075 + 7;
        final jackPaint = Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: const [
              AppColors.brassLight,
              AppColors.brass,
              Color(0xFF7A5C22)
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: radius));
        canvas.drawCircle(
            centre + const Offset(0, 3),
            radius,
            Paint()
              ..color = Colors.black.withValues(alpha: 0.4)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
        canvas.drawCircle(centre, radius, jackPaint);
        canvas.drawCircle(
            centre, radius * 0.42, Paint()..color = AppColors.bakelite);
        // Lamp above each jack, breathing amber.
        final breathe =
            0.55 + 0.45 * math.sin(t * math.pi * 2 + (c + r * 5) * 1.4);
        final lampCentre = centre + Offset(0, -radius - 11);
        canvas.drawCircle(
            lampCentre,
            5.5,
            Paint()
              ..color = AppColors.lamp.withValues(alpha: breathe)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
        canvas.drawCircle(lampCentre, 3.2, Paint()..color = AppColors.lamp);
      }
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.t != t || old.intensity != intensity;
}

/// Ivory handset panel: perspective-tilted plate for the live preview.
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
          color: AppColors.ivory,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.brass, width: 2),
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
        color: AppColors.ivory,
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
