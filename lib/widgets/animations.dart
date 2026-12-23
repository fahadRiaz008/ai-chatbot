import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';

/// BotStudio motion: emerald glass depth, soft scroll reveal.

/// Portfolio-style soft scroll reveal: hidden until it scrolls into
/// view, then glides up with a fade (56px rise, easeOutCubic) — the
/// same soft scroll animation as Fahad's portfolio. Standing rule:
/// every web app in this series uses this on cards and sections.
class ScrollReveal extends StatefulWidget {
  const ScrollReveal(
      {super.key,
      required this.child,
      this.rise = 56,
      this.delay = Duration.zero});

  final Widget child;
  final double rise;
  final Duration delay;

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
      if (widget.delay == Duration.zero) {
        _controller.forward();
      } else {
        Future.delayed(widget.delay, () {
          if (mounted) _controller.forward();
        });
      }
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
            child: Transform.scale(scale: 0.97 + 0.03 * t, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// BotStudio mascot mark — matches the professional app icon:
/// emerald chat bubble, big shiny blinking eyes, soft blush,
/// gentle smile, amber antenna dot on deep emerald.
/// Gently bobs and tilts so it feels alive; [still] freezes it.
class BotMark extends StatefulWidget {
  const BotMark({super.key, this.size = 42, this.still = false});
  final double size;
  final bool still;
  @override
  State<BotMark> createState() => _BotMarkState();
}

class _BotMarkState extends State<BotMark> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600));
  @override
  void initState() {
    super.initState();
    if (!widget.still) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = widget.still ? 0.0 : _c.value;
        final bob = math.sin(t * math.pi * 2) * size * 0.035;
        final tilt = math.sin(t * math.pi * 2 + 0.6) * 0.045;
        return Transform.translate(
          offset: Offset(0, bob),
          child: Transform.rotate(angle: tilt, child: child),
        );
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0A4A3E), Color(0xFF06332B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(size * 0.30),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldDeep.withValues(alpha: 0.40),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.30),
          child: Image.network(
            'https://fahad-ai-chatbot.web.app/icons/Icon-512.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => CustomPaint(
              size: Size(size, size),
              painter: _CharacterPainter(
                id: 'bubble',
                t: 0.25,
                body: const [
                  Color(0xFF17B98A),
                  Color(0xFF0B7A5C),
                  Color(0xFF075E47)
                ],
                accent: const Color(0xFFF2B134),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the mascot bubble itself (used inside [BotMark] tile and,
/// larger, as the living hero character via [Mascot]).
enum MascotAccessory { none, cap, cross, cloche, bag }

class _MascotPainter extends CustomPainter {
  _MascotPainter({
    this.t = 0,
    this.accessory = MascotAccessory.none,
    this.bodyColors = const [
      Color(0xFF17B98A),
      Color(0xFF0B7A5C),
      Color(0xFF075E47)
    ],
  });
  final double t;
  final MascotAccessory accessory;
  final List<Color> bodyColors;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final glow = 0.5 + 0.5 * math.sin(t * math.pi * 2);
    // Antenna stem + amber dot (dot glows like a live lamp).
    final stem = Paint()
      ..color = const Color(0xFF12A37E)
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(w * 0.50, h * 0.30), Offset(w * 0.50, h * 0.17), stem);
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.135),
      w * 0.085,
      Paint()
        ..color = AppColors.amberLight.withValues(alpha: 0.35 + 0.35 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.135),
      w * 0.052,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [Color(0xFFFFD98A), Color(0xFFF59E0B)],
        ).createShader(Rect.fromCircle(
            center: Offset(w * 0.50, h * 0.135), radius: w * 0.052)),
    );
    // Bubble body with tail.
    final body = Path()
      ..addRRect(RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.16, h * 0.29, w * 0.68, h * 0.47),
        topLeft: Radius.circular(w * 0.20),
        topRight: Radius.circular(w * 0.20),
        bottomLeft: Radius.circular(w * 0.20),
        bottomRight: Radius.circular(w * 0.20),
      ))
      ..moveTo(w * 0.42, h * 0.74)
      ..quadraticBezierTo(w * 0.44, h * 0.86, w * 0.40, h * 0.90)
      ..quadraticBezierTo(w * 0.54, h * 0.86, w * 0.62, h * 0.75)
      ..close();
    canvas.drawPath(
      body.shift(Offset(0, h * 0.02)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: bodyColors,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(w * 0.16, h * 0.29, w * 0.68, h * 0.61)),
    );
    // Soft sheen.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.10, h * 0.16, w * 0.80, h * 0.34),
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.restore();
    _drawAccessory(canvas, size);
    // Big shiny eyes that blink occasionally (alive feel).
    // Blink window: brief close near the end of each cycle.
    final phase = t % 1.0;
    final blink =
        phase > 0.90 ? math.sin((phase - 0.90) / 0.10 * math.pi) : 0.0;
    final eyeOpen = 1.0 - blink * 0.92;
    for (final ex in [0.365, 0.635]) {
      final centre = Offset(w * ex, h * 0.505);
      final ew = w * 0.085;
      final eh = h * 0.085 * eyeOpen;
      // White of eye.
      canvas.drawOval(
        Rect.fromCenter(center: centre, width: ew * 2.15, height: eh * 2.15),
        Paint()..color = Colors.white,
      );
      // Dark pupil.
      canvas.drawOval(
        Rect.fromCenter(center: centre, width: ew * 1.75, height: eh * 1.85),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.4),
            colors: [Color(0xFF3A3A3A), Color(0xFF050505)],
          ).createShader(Rect.fromCenter(
              center: centre, width: ew * 1.75, height: eh * 1.85)),
      );
      if (eyeOpen > 0.35) {
        // Shiny highlights.
        canvas.drawCircle(Offset(centre.dx + ew * 0.38, centre.dy - eh * 0.42),
            ew * 0.30, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(centre.dx - ew * 0.42, centre.dy + eh * 0.45),
            ew * 0.16, Paint()..color = Colors.white.withValues(alpha: 0.85));
      }
    }
    // Soft blush.
    for (final bx in [0.27, 0.73]) {
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * bx, h * 0.615),
            width: w * 0.11,
            height: h * 0.045),
        Paint()
          ..color = const Color(0xFFF49AC1).withValues(alpha: 0.75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    // Smile curve.
    final smile = Path()
      ..moveTo(w * 0.435, h * 0.605)
      ..quadraticBezierTo(w * 0.50, h * 0.665, w * 0.565, h * 0.605);
    canvas.drawPath(
      smile,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.030
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF04382C).withValues(alpha: 0.75),
    );
  }

  void _drawAccessory(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    switch (accessory) {
      case MascotAccessory.none:
        break;
      case MascotAccessory.cap:
        // Graduation cap, tilted, with amber tassel.
        canvas.save();
        canvas.translate(w * 0.50, h * 0.265);
        canvas.rotate(-0.10);
        final board = Path()
          ..moveTo(-w * 0.34, 0)
          ..lineTo(0, -h * 0.105)
          ..lineTo(w * 0.34, 0)
          ..lineTo(0, h * 0.105)
          ..close();
        canvas.drawPath(board, Paint()..color = const Color(0xFF1E2A38));
        canvas.drawPath(
          Path()
            ..moveTo(-w * 0.17, h * 0.045)
            ..quadraticBezierTo(0, h * 0.14, w * 0.17, h * 0.045)
            ..lineTo(w * 0.17, h * 0.10)
            ..quadraticBezierTo(0, h * 0.19, -w * 0.17, h * 0.10)
            ..close(),
          Paint()..color = const Color(0xFF2C3E50),
        );
        canvas.drawLine(
          Offset(w * 0.30, h * 0.01),
          Offset(w * 0.30, h * 0.16),
          Paint()
            ..color = AppColors.amberLight
            ..strokeWidth = w * 0.028
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(w * 0.30, h * 0.185), w * 0.038,
            Paint()..color = const Color(0xFFF59E0B));
        canvas.restore();
      case MascotAccessory.cross:
        // Nurse cap band + cross badge.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.30, h * 0.205, w * 0.40, h * 0.115),
            Radius.circular(w * 0.06),
          ),
          Paint()..color = Colors.white,
        );
        _cross(canvas, Offset(w * 0.50, h * 0.262), w * 0.045,
            const Color(0xFFE5483B));
        canvas.drawCircle(Offset(w * 0.795, h * 0.71), w * 0.115,
            Paint()..color = Colors.white);
        canvas.drawCircle(
            Offset(w * 0.795, h * 0.71),
            w * 0.115,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * 0.018
              ..color = const Color(0xFF0E7C86).withValues(alpha: 0.35));
        _cross(canvas, Offset(w * 0.795, h * 0.71), w * 0.062,
            const Color(0xFFE5483B));
      case MascotAccessory.cloche:
        // Silver serving cloche perched on top.
        final dome = Path()
          ..moveTo(w * 0.24, h * 0.30)
          ..quadraticBezierTo(w * 0.26, h * 0.13, w * 0.50, h * 0.125)
          ..quadraticBezierTo(w * 0.74, h * 0.13, w * 0.76, h * 0.30)
          ..close();
        canvas.drawPath(
          dome,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFF4F6F7), Color(0xFFB9C6CC), Color(0xFF8FA3AB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(
                Rect.fromLTWH(w * 0.24, h * 0.12, w * 0.52, h * 0.19)),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.20, h * 0.295, w * 0.60, h * 0.038),
            Radius.circular(w * 0.02),
          ),
          Paint()..color = const Color(0xFF7E939C),
        );
        canvas.drawCircle(Offset(w * 0.50, h * 0.115), w * 0.040,
            Paint()..color = const Color(0xFFF59E0B));
        canvas.drawOval(
          Rect.fromLTWH(w * 0.33, h * 0.16, w * 0.16, h * 0.07),
          Paint()..color = Colors.white.withValues(alpha: 0.65),
        );
      case MascotAccessory.bag:
        // Amber shopping bag tucked at the side.
        canvas.drawArc(
          Rect.fromLTWH(w * 0.665, h * 0.545, w * 0.17, h * 0.16),
          math.pi,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.030
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF8A5A12),
        );
        final bag = Path()
          ..moveTo(w * 0.625, h * 0.615)
          ..lineTo(w * 0.875, h * 0.615)
          ..lineTo(w * 0.845, h * 0.845)
          ..quadraticBezierTo(w * 0.75, h * 0.875, w * 0.655, h * 0.845)
          ..close();
        canvas.drawPath(
          bag,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFF0C56B), Color(0xFFE09A1F)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(
                Rect.fromLTWH(w * 0.62, h * 0.61, w * 0.26, h * 0.27)),
        );
        canvas.drawCircle(Offset(w * 0.75, h * 0.73), w * 0.045,
            Paint()..color = Colors.white.withValues(alpha: 0.9));
        canvas.drawCircle(Offset(w * 0.75, h * 0.73), w * 0.022,
            Paint()..color = const Color(0xFF7C5CBF));
    }
  }

  void _cross(Canvas canvas, Offset c, double r, Color color) {
    final paint = Paint()..color = color;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: r * 0.72, height: r * 2),
            Radius.circular(r * 0.18)),
        paint);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: r * 2, height: r * 0.72),
            Radius.circular(r * 0.18)),
        paint);
  }

  @override
  bool shouldRepaint(_MascotPainter old) =>
      old.t != t || old.accessory != accessory || old.bodyColors != bodyColors;
}

/// Unique cute mascot per business type — school cap, clinic cross,
/// restaurant cloche, shop bag — same sweet face, own colours.
/// Never a generic flat icon (and never blank).
class BusinessBotMark extends StatefulWidget {
  const BusinessBotMark(
      {super.key, required this.type, this.size = 56, this.still = false});
  final BusinessType type;
  final double size;
  final bool still;
  @override
  State<BusinessBotMark> createState() => _BusinessBotMarkState();
}

class _BusinessBotMarkState extends State<BusinessBotMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3000));
  @override
  void initState() {
    super.initState();
    if (!widget.still) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  (MascotAccessory, List<Color>, List<Color>) get _style =>
      switch (widget.type) {
        BusinessType.school => (
            MascotAccessory.cap,
            const [Color(0xFF17B98A), Color(0xFF0B7A5C), Color(0xFF075E47)],
            const [Color(0xFF0A4A3E), Color(0xFF06332B)],
          ),
        BusinessType.clinic => (
            MascotAccessory.cross,
            const [Color(0xFF2BB3C0), Color(0xFF0E7C86), Color(0xFF0A5A66)],
            const [Color(0xFF083F4A), Color(0xFF052E38)],
          ),
        BusinessType.restaurant => (
            MascotAccessory.cloche,
            const [Color(0xFFF08A4B), Color(0xFFD96C33), Color(0xFFB4502E)],
            const [Color(0xFF5C2A16), Color(0xFF3F1D0F)],
          ),
        BusinessType.other => (
            MascotAccessory.none,
            const [Color(0xFF17B98A), Color(0xFF0B7A5C), Color(0xFF075E47)],
            const [Color(0xFF0A4A3E), Color(0xFF06332B)],
          ),
        BusinessType.shop => (
            MascotAccessory.bag,
            const [Color(0xFF9B7EDE), Color(0xFF7C5CBF), Color(0xFF5B4396)],
            const [Color(0xFF37265E), Color(0xFF261A45)],
          ),
      };

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final (accessory, body, tile) = _style;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = widget.still ? 0.0 : _c.value;
        return Transform.translate(
          offset: Offset(0, math.sin(t * math.pi * 2) * size * 0.03),
          child: Transform.rotate(
              angle: math.sin(t * math.pi * 2 + 0.6) * 0.04, child: child),
        );
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: tile,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(size * 0.30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: tile.last.withValues(alpha: 0.45),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            size: Size(size, size),
            painter: _MascotPainter(
              t: widget.still ? 0.25 : _c.value,
              accessory: accessory,
              bodyColors: body,
            ),
          ),
        ),
      ),
    );
  }
}

/// The living mascot, large: bobbing, tilting, antenna glowing,
/// with expanding live-pulse rings behind it.
class Mascot extends StatefulWidget {
  const Mascot({super.key, this.size = 150});
  final double size;
  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 1.5,
      height: s * 1.5,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final bob = math.sin(t * math.pi * 2) * s * 0.045;
          final tilt = math.sin(t * math.pi * 2 + 0.7) * 0.05;
          final breathe = 1 + math.sin(t * math.pi * 2) * 0.018;
          return Stack(
            alignment: Alignment.center,
            children: [
              // Live pulse rings.
              for (var i = 0; i < 2; i++)
                Builder(builder: (_) {
                  final p = (t + i * 0.5) % 1.0;
                  final d = s * (0.95 + p * 0.75);
                  return Container(
                    width: d,
                    height: d,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.amberLight
                            .withValues(alpha: 0.35 * (1 - p)),
                        width: 2,
                      ),
                    ),
                  );
                }),
              Transform.translate(
                offset: Offset(0, bob),
                child: Transform.rotate(
                  angle: tilt,
                  child: Transform.scale(
                    scale: breathe,
                    child: CustomPaint(
                      size: Size(s, s),
                      painter: _MascotPainter(t: t),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Breathing aurora backdrop: emerald/amber light slowly drifting
/// over ivory (or deep emerald when [dark]), so screens feel alive
/// instead of flat. Painted, cheap, no images.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, this.dark = false, required this.child});
  final bool dark;
  final Widget child;
  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))
        ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _AuroraPainter(t: _c.value, dark: widget.dark),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({required this.t, required this.dark});
  final double t;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = dark ? AppColors.emeraldDeep : AppColors.bg,
    );
    final w = size.width, h = size.height;
    void blob(double cx, double cy, double r, Color color, double alpha) {
      final centre = Offset(cx, cy);
      canvas.drawCircle(
        centre,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: centre, radius: r)),
      );
    }

    final drift = math.sin(t * math.pi * 2);
    final drift2 = math.cos(t * math.pi * 2);
    final a = dark ? 0.34 : 0.20;
    blob(w * (0.88 + 0.05 * drift), h * 0.02, w * 0.62, const Color(0xFF17B98A),
        a);
    blob(w * (0.05 + 0.04 * drift2), h * 0.30, w * 0.55, AppColors.amberLight,
        dark ? 0.22 : 0.16);
    blob(w * (0.75 + 0.04 * drift2), h * 0.95, w * 0.58,
        const Color(0xFF0E8A6B), a * 0.8);
    blob(w * 0.35, h * (0.62 + 0.03 * drift), w * 0.45, AppColors.amber,
        dark ? 0.14 : 0.08);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.t != t || old.dark != dark;
}

/// Mini chat bubbles gently rising and fading — the bot at work.
class FloatingBubbles extends StatefulWidget {
  const FloatingBubbles({super.key, this.count = 7});
  final int count;
  @override
  State<FloatingBubbles> createState() => _FloatingBubblesState();
}

class _FloatingBubblesState extends State<FloatingBubbles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 9))
        ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            CustomPaint(painter: _BubblesPainter(_c.value, widget.count)),
      ),
    );
  }
}

class _BubblesPainter extends CustomPainter {
  _BubblesPainter(this.t, this.count);
  final double t;
  final int count;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < count; i++) {
      final seed = (i * 0.618) % 1.0;
      final p = (t * (0.7 + seed * 0.6) + seed) % 1.0;
      final x = size.width * (0.08 + 0.84 * ((seed * 7.3) % 1.0)) +
          math.sin((p + seed) * math.pi * 4) * 8;
      final y = size.height * (1.05 - p * 1.15);
      final r = 7.0 + seed * 13;
      final fade = math.sin(p * math.pi).clamp(0.0, 1.0);
      final rect = Rect.fromLTWH(x - r, y - r * 0.72, r * 2, r * 1.44);
      final bubble = RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(r * 0.72),
        topRight: Radius.circular(r * 0.72),
        bottomLeft: Radius.circular(r * 0.72),
        bottomRight: Radius.circular(r * 0.22),
      );
      canvas.drawRRect(
        bubble,
        Paint()
          ..color = (i.isEven ? Colors.white : AppColors.amberLight)
              .withValues(alpha: 0.16 * fade),
      );
      canvas.drawRRect(
        bubble,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.35 * fade),
      );
      for (var d = 0; d < 3; d++) {
        canvas.drawCircle(
          Offset(x - r * 0.42 + d * r * 0.42, y),
          r * 0.11,
          Paint()..color = Colors.white.withValues(alpha: 0.55 * fade),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BubblesPainter old) => old.t != t;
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

/// Premium ring gauge (0..1): emerald arc, amber tip, Jakarta value.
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
  const HoverLift(
      {super.key,
      required this.child,
      this.borderRadius = 20,
      this.delay = Duration.zero});

  final Widget child;
  final double borderRadius;
  final Duration delay;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovering = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return ScrollReveal(
      delay: widget.delay,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() {
          _hovering = false;
          _pressed = false;
        }),
        child: Listener(
          onPointerDown: (_) => setState(() => _pressed = true),
          onPointerUp: (_) => setState(() => _pressed = false),
          onPointerCancel: (_) => setState(() => _pressed = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(
                0, _hovering && !_pressed ? -5 : 0, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: [
                BoxShadow(
                  color: AppColors.emerald
                      .withValues(alpha: _hovering ? 0.28 : 0.0),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: AnimatedScale(
              scale: _pressed ? 0.98 : 1.0,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutBack,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Press feedback: child gently squashes while tapped, springs back.
/// Wrap buttons/tiles so every tap feels alive and premium.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.scale = 0.96});
  final Widget child;
  final double scale;
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Counts a number up once on entrance (easeOutCubic), then only
/// glides briefly if the value itself changes. Never loops.
class AnimatedCount extends StatefulWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.delay = Duration.zero,
  });

  final double value;
  final String Function(double) format;
  final TextStyle? style;
  final Duration delay;

  @override
  State<AnimatedCount> createState() => _AnimatedCountState();
}

class _AnimatedCountState extends State<AnimatedCount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1000));
  double _from = 0;
  late double _to = widget.value;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void didUpdateWidget(AnimatedCount old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _from = _displayed;
      _to = widget.value;
      _c
        ..duration = const Duration(milliseconds: 500)
        ..forward(from: 0);
    }
  }

  double get _displayed =>
      _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) =>
          Text(widget.format(_displayed), style: widget.style),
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

/// User-chosen mascot variant (the form picker): same sweet
/// drawn face, own body colours + accessory per variant.
class MascotVariantMark extends StatefulWidget {
  const MascotVariantMark({
    super.key,
    required this.variantId,
    this.size = 56,
    this.still = false,
  });
  final String variantId;
  final double size;
  final bool still;
  @override
  State<MascotVariantMark> createState() => _MascotVariantMarkState();
}

class _MascotVariantMarkState extends State<MascotVariantMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3000));
  @override
  void initState() {
    super.initState();
    if (!widget.still) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = MascotVariants.byId(widget.variantId);
    final size = widget.size;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = widget.still ? 0.0 : _c.value;
        final bob = math.sin(t * math.pi * 2) * size * 0.035;
        return Transform.translate(offset: Offset(0, bob), child: child);
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [for (final c in v.bg) Color(c)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(size * 0.30),
          boxShadow: [
            BoxShadow(
              color: Color(v.bg.last).withValues(alpha: 0.45),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: MascotVariants.normalize(widget.variantId) == 'bubble'
            ? ClipRRect(
                borderRadius: BorderRadius.circular(size * 0.30),
                child: Image.network(
                  'https://fahad-ai-chatbot.web.app/icons/Icon-512.png',
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => CustomPaint(
                    size: Size(size, size),
                    painter: _CharacterPainter(
                      id: 'bubble',
                      t: 0.25,
                      body: [for (final c in v.body) Color(c)],
                      accent: Color(v.accent),
                    ),
                  ),
                ),
              )
            : AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(
                  size: Size(size, size),
                  painter: _CharacterPainter(
                    id: MascotVariants.normalize(widget.variantId),
                    t: widget.still ? 0.25 : _c.value,
                    body: [for (final c in v.body) Color(c)],
                    accent: Color(v.accent),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Six distinct assistant characters, drawn on canvas. widget.js
/// mirrors the same silhouettes as SVG on customer websites.
class _CharacterPainter extends CustomPainter {
  _CharacterPainter(
      {required this.id,
      required this.t,
      required this.body,
      required this.accent});
  final String id;
  final double t;
  final List<Color> body;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final blink = (t % 1) > 0.93 ? 0.15 : 1.0;
    Paint fill(Color c) => Paint()..color = c;
    Paint bodyPaint() => Paint()
      ..shader = LinearGradient(
              colors: body,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight)
          .createShader(const Rect.fromLTWH(8, 8, 84, 84));
    void eyes(double y,
        {double gap = 13, Color c = const Color(0xFF12211C), double r = 6}) {
      for (final dx in [-gap, gap]) {
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(50 + dx, y),
                width: r * 2,
                height: r * 2 * blink),
            fill(c));
        if (blink > 0.5) {
          canvas.drawCircle(Offset(52 + dx, y - 2.5), 2.1, fill(Colors.white));
        }
      }
    }

    void blush(double y, {double gap = 24}) {
      for (final dx in [-gap, gap]) {
        canvas.drawOval(
            Rect.fromCenter(center: Offset(50 + dx, y), width: 11, height: 6),
            fill(const Color(0xBFF096AA)));
      }
    }

    void smile(double y, {Color c = const Color(0xFF12211C)}) {
      canvas.drawArc(
          Rect.fromCenter(center: Offset(50, y - 3), width: 17, height: 13),
          0.25,
          2.65,
          false,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
    }

    void shine(double x, double y, double w) => canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.42),
        fill(Colors.white.withValues(alpha: 0.38)));

    switch (id) {
      case 'helmet':
        // Hooded companion: rounded helmet shell, cream face, visor swoop.
        canvas.drawCircle(const Offset(50, 52), 38, bodyPaint());
        canvas.drawArc(const Rect.fromLTWH(12, 14, 76, 76), math.pi, math.pi,
            true, fill(accent.withValues(alpha: 0.9)));
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(50, 56), width: 56, height: 50),
            fill(const Color(0xFFFFF1DC)));
        final hair = Path()
          ..moveTo(24, 48)
          ..quadraticBezierTo(34, 28, 52, 34)
          ..quadraticBezierTo(70, 28, 76, 48)
          ..quadraticBezierTo(62, 38, 50, 42)
          ..quadraticBezierTo(36, 38, 24, 48)
          ..close();
        canvas.drawPath(hair, fill(const Color(0xFF20302B)));
        eyes(58, gap: 11, r: 5);
        blush(67, gap: 19);
        smile(66);
        canvas.drawCircle(const Offset(50, 15), 5, fill(accent));
        shine(32, 30, 20);
      case 'orb':
        // Glass orb assistant: translucent sphere, orbit ring, inner face.
        canvas.drawCircle(
            const Offset(50, 50), 36, fill(body[1].withValues(alpha: 0.55)));
        canvas.drawCircle(
            const Offset(50, 50),
            36,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..color = Colors.white.withValues(alpha: 0.75));
        canvas.save();
        canvas.translate(50, 52);
        canvas.rotate(-0.32);
        canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 96, height: 30),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = accent);
        canvas.restore();
        canvas.drawCircle(const Offset(88, 34), 5.5, fill(accent));
        eyes(48, gap: 12, c: Colors.white, r: 5.5);
        blush(58, gap: 21);
        smile(58, c: Colors.white);
        shine(34, 30, 26);
      case 'botfriend':
        // Rounded bot friend: soft squircle head, ear knobs, screen face.
        for (final x in [13.0, 87.0]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(center: Offset(x, 54), width: 11, height: 22),
                  const Radius.circular(6)),
              fill(accent));
        }
        canvas.drawLine(
            const Offset(50, 20),
            const Offset(50, 9),
            Paint()
              ..color = body[1]
              ..strokeWidth = 4
              ..strokeCap = StrokeCap.round);
        canvas.drawCircle(const Offset(50, 8), 5, fill(accent));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(16, 20, 68, 64), const Radius.circular(24)),
            bodyPaint());
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(25, 31, 50, 42), const Radius.circular(18)),
            fill(const Color(0xFF10231E)));
        eyes(48, gap: 11, c: const Color(0xFF7CF2D3), r: 5);
        smile(60, c: const Color(0xFF7CF2D3));
        shine(36, 28, 22);
      case 'comet':
        // Star comet assistant: five-point star, trailing swoosh.
        final trail = Path()
          ..moveTo(58, 74)
          ..quadraticBezierTo(38, 92, 12, 90)
          ..quadraticBezierTo(34, 80, 44, 66)
          ..close();
        canvas.drawPath(trail, fill(accent.withValues(alpha: 0.85)));
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 40.0 : 19.0;
          final a = -math.pi / 2 + i * math.pi / 5;
          final pt = Offset(52 + r * math.cos(a), 48 + r * math.sin(a));
          i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
        }
        star.close();
        canvas.drawPath(star, bodyPaint());
        eyes(47, gap: 10, r: 5);
        blush(56, gap: 17);
        smile(56);
        shine(40, 30, 18);
      case 'headphones':
        // Speech bubble with headphones + mic.
        final bubble = Path()
          ..moveTo(18, 34)
          ..quadraticBezierTo(18, 18, 36, 18)
          ..lineTo(64, 18)
          ..quadraticBezierTo(82, 18, 82, 34)
          ..lineTo(82, 56)
          ..quadraticBezierTo(82, 72, 64, 72)
          ..lineTo(56, 72)
          ..lineTo(43, 88)
          ..quadraticBezierTo(40, 91, 39, 86)
          ..lineTo(38, 72)
          ..lineTo(36, 72)
          ..quadraticBezierTo(18, 72, 18, 56)
          ..close();
        canvas.drawPath(bubble, bodyPaint());
        canvas.drawArc(
            const Rect.fromLTWH(14, 8, 72, 62),
            math.pi,
            math.pi,
            false,
            Paint()
              ..color = const Color(0xFF20302B)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeCap = StrokeCap.round);
        for (final x in [14.0, 86.0]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(center: Offset(x, 46), width: 14, height: 26),
                  const Radius.circular(7)),
              fill(accent));
        }
        canvas.drawArc(
            const Rect.fromLTWH(56, 52, 34, 30),
            0.2,
            1.5,
            false,
            Paint()
              ..color = const Color(0xFF20302B)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..strokeCap = StrokeCap.round);
        canvas.drawCircle(const Offset(60, 79), 4.5, fill(accent));
        eyes(44, gap: 12);
        blush(54, gap: 22);
        smile(54);
        shine(35, 27, 22);
      default: // Sweet Bubble
        canvas.drawLine(
            const Offset(50, 17),
            const Offset(50, 7),
            Paint()
              ..color = body[1]
              ..strokeWidth = 3.5
              ..strokeCap = StrokeCap.round);
        canvas.drawCircle(const Offset(50, 6), 4.5, fill(accent));
        final bubble = Path()
          ..moveTo(14, 32)
          ..quadraticBezierTo(14, 16, 32, 16)
          ..lineTo(68, 16)
          ..quadraticBezierTo(86, 16, 86, 32)
          ..lineTo(86, 57)
          ..quadraticBezierTo(86, 73, 68, 73)
          ..lineTo(58, 73)
          ..lineTo(45, 89)
          ..quadraticBezierTo(42, 92, 41, 87)
          ..lineTo(40, 73)
          ..lineTo(32, 73)
          ..quadraticBezierTo(14, 73, 14, 57)
          ..close();
        canvas.drawPath(bubble, bodyPaint());
        eyes(44, gap: 13, r: 6.5);
        blush(55, gap: 23);
        smile(55);
        shine(34, 27, 26);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CharacterPainter old) =>
      old.id != id || old.t != t || old.body != body || old.accent != accent;
}
