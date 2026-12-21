import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Signature "Neural Pulse" motion system for this app.
///
/// Every system in Fahad's series gets its own living identity.
/// Inventory has emerald Aurora Glass; this chatbot studio has a
/// neural network that breathes — glowing nodes fire pulses along
/// their connections, chat bubbles morph in with a spring, and the
/// typing wave ripples like a signal. Plus the portfolio soft scroll
/// reveal (fade + 56px rise, easeOutCubic) on cards and sections.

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

/// The Neural Pulse itself: a small living neural network. Nodes glow
/// and breathe, bright pulses travel along the connections, and the
/// whole web slowly drifts — the bot "thinking", made visible.
class NeuralPulse extends StatefulWidget {
  const NeuralPulse({super.key, this.height = 170, this.intensity = 1});

  final double height;

  /// 1 = idle breathing; higher = faster/brighter (bot is thinking).
  final double intensity;

  @override
  State<NeuralPulse> createState() => _NeuralPulseState();
}

class _NeuralPulseState extends State<NeuralPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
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
          painter: _NeuralPainter(
            t: _controller.value,
            intensity: widget.intensity,
          ),
        ),
      ),
    );
  }
}

class _NeuralPainter extends CustomPainter {
  _NeuralPainter({required this.t, required this.intensity});

  final double t;
  final double intensity;

  // Fixed node layout (fractions of size) so the web feels designed,
  // not random: three loose "layers" like a real neural net.
  static const _nodes = <Offset>[
    Offset(0.06, 0.30),
    Offset(0.08, 0.72),
    Offset(0.30, 0.16),
    Offset(0.33, 0.52),
    Offset(0.29, 0.86),
    Offset(0.56, 0.28),
    Offset(0.58, 0.68),
    Offset(0.80, 0.14),
    Offset(0.83, 0.50),
    Offset(0.79, 0.84),
    Offset(0.96, 0.38),
  ];
  static const _links = <(int, int)>[
    (0, 2),
    (0, 3),
    (1, 3),
    (1, 4),
    (2, 5),
    (3, 5),
    (3, 6),
    (4, 6),
    (5, 7),
    (5, 8),
    (6, 8),
    (6, 9),
    (7, 10),
    (8, 10),
    (2, 3),
    (5, 6),
    (8, 9),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (var i = 0; i < _nodes.length; i++)
        Offset(
          _nodes[i].dx * size.width + math.sin(t * math.pi * 2 + i * 1.7) * 5,
          _nodes[i].dy * size.height + math.cos(t * math.pi * 2 + i * 2.3) * 5,
        ),
    ];

    for (var i = 0; i < _links.length; i++) {
      final (a, b) = _links[i];
      final from = points[a], to = points[b];
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = AppColors.cyan.withValues(alpha: 0.16)
          ..strokeWidth = 1.2,
      );
      // A bright pulse travelling along the connection.
      final phase = (t * intensity + i * 0.37) % 1.0;
      final pulse = Offset.lerp(from, to, phase)!;
      final fade = math.sin(phase * math.pi);
      canvas.drawCircle(
        pulse,
        2.6,
        Paint()
          ..color = AppColors.cyan.withValues(alpha: 0.85 * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }

    for (var i = 0; i < points.length; i++) {
      final breathe =
          0.5 + 0.5 * math.sin(t * math.pi * 2 * intensity + i * 1.3);
      final radius = 3.2 + breathe * 2.4;
      final color = i.isEven ? AppColors.violetSoft : AppColors.cyan;
      canvas.drawCircle(
        points[i],
        radius * 2.6,
        Paint()
          ..color = color.withValues(alpha: 0.16 + breathe * 0.14)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(points[i], radius, Paint()..color = color);
      canvas.drawCircle(
        points[i],
        radius * 0.45,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_NeuralPainter old) =>
      old.t != t || old.intensity != intensity;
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
                        AppColors.violet,
                        AppColors.cyan,
                        lift,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.cyan.withValues(alpha: 0.45 * lift),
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

/// Lifts with a violet glow on hover (web), wrapped in ScrollReveal.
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
                    AppColors.violet.withValues(alpha: _hovering ? 0.35 : 0.0),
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
                    color: AppColors.cyan.withValues(alpha: 0.4),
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
