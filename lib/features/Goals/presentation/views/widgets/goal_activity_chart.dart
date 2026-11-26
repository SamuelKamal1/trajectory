import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/domain/services/goal_stats_service.dart';

/// Bar chart of the last 14 days of a goal: completed amount per day as a
/// filled bar against the planned amount track. Missed days render their
/// track in red, future days in a light neutral tone.
class GoalActivityChart extends StatelessWidget {
  const GoalActivityChart({super.key, required this.days});

  final List<DayActivity> days;

  @override
  Widget build(BuildContext context) {
    final maxPlanned = days.fold<double>(
      0,
      (max, d) => d.planned > max ? d.planned : max,
    );
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.last14Days,
          style: Styles.textStyle14(context),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 110,
          child: CustomPaint(
            size: Size.infinite,
            painter: _ActivityChartPainter(
              days: days,
              maxPlanned: maxPlanned,
              barColor: primaryColor,
              missedColor: Colors.red,
              trackColor: scheme.surfaceContainerHighest,
              futureColor: scheme.outlineVariant,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            _LegendDot(color: primaryColor, label: context.l10n.completed),
            _LegendDot(color: Colors.red, label: context.l10n.missedDays),
            _LegendDot(
              color: scheme.outlineVariant,
              label: context.l10n.planned,
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Text(
            label,
            style: Styles.textStyle12(context),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ActivityChartPainter extends CustomPainter {
  _ActivityChartPainter({
    required this.days,
    required this.maxPlanned,
    required this.barColor,
    required this.missedColor,
    required this.trackColor,
    required this.futureColor,
  });

  final List<DayActivity> days;
  final double maxPlanned;
  final Color barColor;
  final Color missedColor;
  final Color trackColor;
  final Color futureColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) {
      return;
    }
    final slot = size.width / days.length;
    final barWidth = slot * 0.55;
    final usableHeight = size.height;
    final trackPaint = Paint();
    final barPaint = Paint()..color = barColor;

    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final left = i * slot + (slot - barWidth) / 2;
      final trackHeight = maxPlanned > 0
          ? (day.planned / maxPlanned) * usableHeight
          : 0.0;
      final effectiveTrack = day.planned > 0 ? trackHeight : 3.0;
      trackPaint.color = day.isFuture
          ? futureColor
          : (day.hasMissed ? missedColor : trackColor);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            left,
            size.height - effectiveTrack,
            barWidth,
            effectiveTrack,
          ),
          const Radius.circular(3),
        ),
        trackPaint,
      );
      if (day.completed > 0) {
        final completedHeight = maxPlanned > 0
            ? (day.completed / maxPlanned) * usableHeight
            : 0.0;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              left,
              size.height - completedHeight.clamp(0.0, usableHeight),
              barWidth,
              completedHeight.clamp(0.0, usableHeight),
            ),
            const Radius.circular(3),
          ),
          barPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ActivityChartPainter oldDelegate) {
    return oldDelegate.days != days || oldDelegate.maxPlanned != maxPlanned;
  }
}
