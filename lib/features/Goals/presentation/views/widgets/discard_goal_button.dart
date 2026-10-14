import 'package:flutter/material.dart';
import 'package:trajectory/core/utils/styles.dart';

class DiscardGoalButton extends StatelessWidget {
  const DiscardGoalButton({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: () {
          Navigator.of(context).pop();
        },
        child: Text(
          'Discard Goal',
          style: Styles.textStyle18.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
