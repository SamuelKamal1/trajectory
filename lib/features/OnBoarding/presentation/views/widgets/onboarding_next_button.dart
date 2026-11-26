import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/constant.dart';

class OnBoardingNextButton extends StatelessWidget {
  const OnBoardingNextButton({
    super.key,
    required this.onNext,
    required this.isLast,
  });

  final VoidCallback onNext;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onNext,
        icon: Icon(isLast ? Icons.check : Icons.arrow_forward),
        label: Text(isLast ? context.l10n.getStarted : context.l10n.next),
      ),
    );
  }
}
