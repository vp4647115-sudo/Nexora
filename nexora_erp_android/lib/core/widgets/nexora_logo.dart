import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/nexora_theme.dart';

class NexoraLogo extends StatelessWidget {
  const NexoraLogo({super.key, this.size = 32, this.showWordmark = false});

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final mark = SvgPicture.asset(
      'assets/images/favicon.svg',
      width: size,
      height: size,
    );
    if (!showWordmark) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        Text(
          'NEXORA',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: NexoraTokens.textHeading,
          ),
        ),
      ],
    );
  }
}

class HillsHeroBanner extends StatelessWidget {
  const HillsHeroBanner({
    super.key,
    required this.dateLabel,
    required this.greeting,
    required this.subtitle,
  });

  final String dateLabel;
  final String greeting;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 132),
      decoration: BoxDecoration(
        color: NexoraTokens.heroBackground,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: NexoraTokens.heroBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.bottomRight,
              child: SvgPicture.asset(
                'assets/images/hills.svg',
                fit: BoxFit.cover,
                alignment: Alignment.bottomRight,
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.05, 0.45, 0.82],
                  colors: [
                    NexoraTokens.heroBackground,
                    NexoraTokens.heroBackground.withValues(alpha: 0.86),
                    NexoraTokens.heroBackground.withValues(alpha: 0.12),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dateLabel,
                  style: const TextStyle(
                    color: Color(0xFF294C92),
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  greeting,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF354969),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CampusHeaderArtwork extends StatefulWidget {
  const CampusHeaderArtwork({
    super.key,
    required this.onMenuTap,
    this.height = 200,
  });

  final VoidCallback onMenuTap;
  final double height;

  @override
  State<CampusHeaderArtwork> createState() => _CampusHeaderArtworkState();
}

class _CampusHeaderArtworkState extends State<CampusHeaderArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: const BoxDecoration(color: NexoraTokens.skyBackground),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: SvgPicture.asset(
              'assets/images/campus.svg',
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
          ),
          // Animated paper plane matching `.flight` in globals.css
          Positioned(
            right: 48,
            top: widget.height * 0.30,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final t = reduceMotion
                    ? 1.0
                    : Curves.easeOutCubic.transform(_controller.value);
                final dx = (1 - t) * -220;
                final dy = math.sin(t * math.pi) * -24 + (1 - t) * 40;
                final angle = (1 - t) * 0.65 - 0.08;
                return Opacity(
                  opacity: (t * 2).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(dx, dy),
                    child: Transform.rotate(angle: angle, child: child),
                  ),
                );
              },
              child: const CustomPaint(
                size: Size(28, 28),
                painter: _PaperPlanePainter(),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const NexoraLogo(size: 32),
                  IconButton(
                    tooltip: 'Choose login role',
                    onPressed: widget.onMenuTap,
                    icon: const Icon(
                      Icons.menu_rounded,
                      color: NexoraTokens.textHeading,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaperPlanePainter extends CustomPainter {
  const _PaperPlanePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 48;
    final sy = size.height / 48;
    canvas.save();
    canvas.scale(sx, sy);

    final mainPath = Path()
      ..moveTo(3, 15)
      ..lineTo(45, 3)
      ..lineTo(30, 43)
      ..lineTo(20, 26)
      ..close();
    canvas.drawPath(mainPath, Paint()..color = Colors.white);
    canvas.drawPath(
      mainPath,
      Paint()
        ..color = const Color(0xFF3569DC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );

    final foldPath = Path()
      ..moveTo(20, 26)
      ..lineTo(45, 3)
      ..lineTo(24, 32)
      ..lineTo(15, 37)
      ..close();
    canvas.drawPath(foldPath, Paint()..color = const Color(0xFF8EB7FF));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
