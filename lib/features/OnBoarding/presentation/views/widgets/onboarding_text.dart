import 'package:material_ui/material_ui.dart';

class OnBoardingText extends StatelessWidget {
  const OnBoardingText({super.key, required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(text, style: style, textAlign: TextAlign.left),
    );
  }
}
