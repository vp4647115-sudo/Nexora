import 'package:material_ui/material_ui.dart';

import '../theme/nexora_theme.dart';

class NexoraCard extends StatelessWidget {
  const NexoraCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(
            color: Color(0x061E3650),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: NexoraTokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: const BorderSide(color: NexoraTokens.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class NexoraIconBox extends StatelessWidget {
  const NexoraIconBox({
    super.key,
    required this.icon,
    required this.toneIndex,
    this.size = 38,
  });

  final IconData icon;
  final int toneIndex;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: NexoraColors.tintColor(toneIndex),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: size * 0.52,
        color: NexoraColors.toneColor(toneIndex),
      ),
    );
  }
}

class NexoraBadge extends StatelessWidget {
  const NexoraBadge({super.key, required this.label, required this.toneIndex});

  final String label;
  final int toneIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: NexoraColors.tintColor(toneIndex),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: NexoraColors.toneColor(toneIndex),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class NexoraSectionHeader extends StatelessWidget {
  const NexoraSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 19, color: NexoraTokens.primaryBlue),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 34),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: const TextStyle(
                      color: NexoraTokens.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: NexoraTokens.primaryBlue,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class NexoraStatCard extends StatelessWidget {
  const NexoraStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.toneIndex,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final int toneIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = NexoraColors.toneColor(toneIndex);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: NexoraCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                NexoraIconBox(icon: icon, toneIndex: toneIndex, size: 30),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF39455B),
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    color: NexoraTokens.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 30,
                    child: CustomPaint(
                      painter: _SparklinePainter(
                        color: color,
                        variant: toneIndex % 4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.color, required this.variant});

  final Color color;
  final int variant;

  static const _series = [
    [0.28, 0.42, 0.36, 0.67, 0.50, 0.58, 0.50, 0.80, 0.70, 0.94],
    [0.33, 0.64, 0.53, 0.75, 0.47, 0.61, 0.53, 0.83, 0.72, 0.89],
    [0.19, 0.42, 0.39, 0.67, 0.56, 0.75, 0.61, 0.86, 0.75, 0.94],
    [0.28, 0.50, 0.42, 0.58, 0.56, 0.86, 0.64, 0.81, 0.72, 0.89],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pts = _series[variant];
    final line = Path();
    final fill = Path()..moveTo(0, size.height);

    for (var i = 0; i < pts.length; i++) {
      final x = size.width * i / (pts.length - 1);
      final y = size.height * (1 - pts[i]);
      if (i == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
      fill.lineTo(x, y);
    }
    fill.lineTo(size.width, size.height);
    fill.close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.variant != variant;
}

class NexoraRowTile extends StatelessWidget {
  const NexoraRowTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.toneIndex,
    required this.onTap,
    this.badge,
    this.badgeTone,
    this.leadingTime,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final int toneIndex;
  final VoidCallback onTap;
  final String? badge;
  final int? badgeTone;
  final String? leadingTime;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            if (leadingTime != null) ...[
              SizedBox(
                width: 66,
                child: Text(
                  leadingTime!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    color: NexoraTokens.textPrimary,
                  ),
                ),
              ),
              Container(
                width: 3,
                height: 36,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: toneIndex.isEven
                      ? const Color(0xFF729CF3)
                      : const Color(0xFF8D74E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ] else ...[
              NexoraIconBox(icon: icon, toneIndex: toneIndex),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                      color: NexoraTokens.textPrimary,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (badge != null && badge!.isNotEmpty)
              NexoraBadge(label: badge!, toneIndex: badgeTone ?? toneIndex)
            else
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: Color(0xFF8491A5),
              ),
          ],
        ),
      ),
    );
  }
}
