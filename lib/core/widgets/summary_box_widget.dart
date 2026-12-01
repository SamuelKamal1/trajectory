import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/widgets/custom_circular_progress_indicator_widget.dart';

class SummaryBox extends StatelessWidget {
  const SummaryBox({
    super.key,
    required this.content,
    this.progress = 0.7,
    this.progressLabel,
    this.title,
    this.showSpacer = true,
    this.bottomContent,
  });

  final Widget content;
  final double progress;

  /// Shown in the ring instead of the percentage when the value is unknown.
  final String? progressLabel;
  final Widget? title;
  final bool showSpacer;
  final Widget? bottomContent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?title,
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CustomCircularProgressIndicator(
                progress: progress,
                label: progressLabel,
              ),
              if (showSpacer) ...[
                const Spacer(),
                content,
              ] else
                Expanded(child: content),
            ],
          ),
          ?bottomContent,
        ],
      ),
    );
  }
}
