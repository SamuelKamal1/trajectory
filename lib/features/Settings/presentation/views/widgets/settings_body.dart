import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_banner.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list.dart';

class SettingsBody extends StatelessWidget {
  const SettingsBody({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: Styles.textStyle26.copyWith(color: Colors.grey[800]),
            ),
            const SizedBox(height: 20),
            SettingsBanner(),
            const SizedBox(height: 20),
            SettingsList(),
          ],
        ),
      ),
    );
  }
}
