import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Original two-stripe brand mark from the approved design reference.
class SaathiMark extends StatelessWidget {
  const SaathiMark({super.key, this.size = 35, this.color = AppTheme.burgundy});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _BrandPainter(color)),
    ),
  );
}

class _BrandPainter extends CustomPainter {
  const _BrandPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = size.width * .22
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * .16, size.height * .85),
      Offset(size.width * .61, size.height * .16),
      p,
    );
    canvas.drawLine(
      Offset(size.width * .48, size.height * .85),
      Offset(size.width * .93, size.height * .16),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandPainter oldDelegate) =>
      oldDelegate.color != color;
}

class SaathiIconTile extends StatelessWidget {
  const SaathiIconTile({super.key, required this.icon, this.size = 47});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, size: size * .56, color: colors.onPrimaryContainer),
    );
  }
}

class SaathiActionCard extends StatelessWidget {
  const SaathiActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.available = true,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 145),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  color: theme.colorScheme.onPrimaryContainer,
                  size: 30,
                ),
                const SizedBox(height: 9),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(title, style: theme.textTheme.titleMedium),
                    ),
                    Icon(
                      available ? Icons.chevron_right : Icons.schedule_outlined,
                      size: 20,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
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

class SaathiServiceRow extends StatelessWidget {
  const SaathiServiceRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              SaathiIconTile(icon: icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gradient hero, with vector-like speech graphics created as Flutter widgets.
/// The illustration is removed rather than squeezed when text is enlarged.
class SaathiHero extends StatelessWidget {
  const SaathiHero({
    super.key,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onPressed,
  });
  final String title, subtitle, actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highContrast = theme.colorScheme.primary != AppTheme.burgundy;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: highContrast
                ? [theme.colorScheme.primary, theme.colorScheme.primary]
                : const [Color(0xFFB13A4B), AppTheme.wine],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showArt =
                constraints.maxWidth >= 340 &&
                MediaQuery.textScalerOf(context).scale(16) <= 20;
            final wide = constraints.maxWidth >= 610;
            return Stack(
              children: [
                if (showArt)
                  const Positioned(right: -48, bottom: -72, child: _HeroArc()),
                if (showArt)
                  Positioned(
                    right: wide ? 45 : 14,
                    top: wide ? 68 : 81,
                    child: const ExcludeSemantics(child: _SpeechBubbles()),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    23,
                    25,
                    showArt ? (wide ? 180 : 112) : 23,
                    25,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontSize: wide ? 40 : 31,
                          color: Colors.white,
                          height: 1.08,
                        ),
                      ),
                      const SizedBox(height: 11),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: onPressed,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.wine,
                        ),
                        icon: const Icon(Icons.auto_awesome, size: 19),
                        label: Text(actionLabel),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeroArc extends StatelessWidget {
  const _HeroArc();
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.6,
    child: Container(
      width: 196,
      height: 135,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(70),
        gradient: const LinearGradient(
          colors: [Color(0xFFE4A0A7), Color(0xFFB94D60)],
        ),
      ),
    ),
  );
}

class _SpeechBubbles extends StatelessWidget {
  const _SpeechBubbles();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 104,
    height: 94,
    child: Stack(
      children: [
        Positioned(
          right: 0,
          top: 0,
          child: _bubble(82, 53, const Color(0xFFD38B95)),
        ),
        Positioned(
          left: 0,
          top: 34,
          child: _bubble(67, 46, const Color(0xFFF2BFC1), dots: true),
        ),
      ],
    ),
  );

  Widget _bubble(
    double width,
    double height,
    Color color, {
    bool dots = false,
  }) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(19),
    ),
    child: dots
        ? const Center(
            child: Icon(Icons.more_horiz, size: 34, color: AppTheme.wine),
          )
        : null,
  );
}
