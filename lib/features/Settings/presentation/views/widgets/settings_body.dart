import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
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
              context.l10n.navSettings,
              style: Styles.textStyle26(
                context,
              ).copyWith(color: Theme.of(context).colorScheme.onSurface),
            ),
            const SizedBox(height: 20),
            SettingsBanner(),
            const SizedBox(height: 20),
            const Expanded(child: SettingsList()),
          ],
        ),
      ),
    );
  }
}
