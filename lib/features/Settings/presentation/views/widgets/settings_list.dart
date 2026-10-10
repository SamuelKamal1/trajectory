import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_divider.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list_item.dart';

class SettingsList extends StatelessWidget {
  const SettingsList({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          SettingsListItem(
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            trailing: Switch(
              value: true,
              onChanged: (value) {
                // ToDO: Implement notification toggle functionality
              },
              activeThumbColor: primaryColor,
              activeTrackColor: primaryColor.withValues(alpha: 0.15),
              inactiveThumbColor: Colors.grey[400],
              trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
            ),
          ),
          SettingsDivider(),
          // ToDo: Add more settings items here as needed
        ],
      ),
    );
  }
}
