import 'dart:io';
import 'release_help.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/notifications/notification_service.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/backup/backup_file_exporter.dart';
import 'package:trajectory/core/backup/backup_service.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list_item.dart';

/// Export/import rows inside the Settings list.
class BackupSettingsSection extends StatefulWidget {
  const BackupSettingsSection({
    super.key,
    this.backupService,
    this.exporter,
    this.onRestored,
  });

  /// Injectable for tests; defaults to the SQLite-backed service.
  final BackupService? backupService;
  final BackupFileExporter? exporter;
  final VoidCallback? onRestored;

  @override
  State<BackupSettingsSection> createState() => _BackupSettingsSectionState();
}

class _BackupSettingsSectionState extends State<BackupSettingsSection> {
  bool _busy = false;

  BackupService get _service => widget.backupService ?? BackupService();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SettingsListItem(
          icon: Icons.upload_outlined,
          title: context.l10n.exportData,
          trailing: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(Icons.chevron_right, color: Colors.grey[400]),
          onTap: _busy ? null : _export,
        ),
        SettingsListItem(
          icon: Icons.content_paste_outlined,
          title: context.l10n.importBackupText,
          trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
          onTap: _busy ? null : () => _import(paste: true),
        ),
        SettingsListItem(
          icon: Icons.download_outlined,
          title: context.l10n.importData,
          trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
          onTap: _busy ? null : _import,
        ),
      ],
    );
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final title = context.l10n.chooseBackupLocation;
      final json = await _service.exportJson();
      final destination = await (widget.exporter ?? BackupFileExporter()).save(
        json,
        title,
      );
      if (destination == null) {
        return; // User cancelled. Do not claim that a backup was saved.
      }
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: PlanningStyle.shape(context),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          title: Text(context.l10n.backupExported),
          content: Text(context.l10n.backupSavedToChosenLocation),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: PlanningStyle.accent(context),
              ),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: json));
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: Text(context.l10n.copyBackup),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: PlanningStyle.accent(context),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(context.l10n.done),
            ),
          ],
        ),
      );
    } on Object catch (error) {
      if (mounted) {
        AppSnakbars.showError(
          context,
          message: context.l10n.exportFailed('$error'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _import({bool paste = false}) async {
    // The backup replaces same-id data, so the user confirms the merge
    // semantics before anything is read or written.
    bool replaceAll = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Theme(
        data: Theme.of(dialogContext).copyWith(
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: PlanningStyle.accent(dialogContext),
            ),
          ),
        ),
        child: StatefulBuilder(
          builder: (dialogContext, setDialog) => AlertDialog(
            backgroundColor: Theme.of(context).colorScheme.surface,
            surfaceTintColor: Colors.transparent,
            shape: PlanningStyle.shape(context),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            title: Text(context.l10n.importBackupConfirm),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(context.l10n.importMergeExplanation),
                  const SizedBox(height: 12),
                  Text(
                    releaseText(
                      context,
                      'الافتراضي: دمج. إعدادات التطبيق الموجودة في النسخة المستوردة ستحل محل إعداداتك الحالية؛ أذونات أندرويد لا تُنقل. النسخ القديمة بدون إعدادات تُبقي إعداداتك الحالية.',
                      'Default: merge. App preferences in the backup replace your current preferences; Android permissions are not portable. Older backups without preferences keep your current preferences.',
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: PlanningStyle.accent(context),
                    value: replaceAll,
                    onChanged: (v) => setDialog(() => replaceAll = v ?? false),
                    title: Text(
                      releaseText(
                        context,
                        'استعادة كاملة بدلاً من الدمج',
                        'Full restore instead of merge',
                      ),
                    ),
                    subtitle: Text(
                      releaseText(
                        context,
                        'تحذف كل الأهداف والسجل الحالي وتستبدلها بمحتوى الملف فقط.',
                        'Deletes ALL current goals and history, replacing them with only the file contents.',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: PlanningStyle.accent(context),
                ),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(context.l10n.cancel),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: PlanningStyle.accent(context),
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(
                  paste ? context.l10n.continueLabel : context.l10n.chooseFile,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    if (replaceAll) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: PlanningStyle.shape(context),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          title: Text(
            releaseText(
              c,
              'تأكيد استبدال كل البيانات',
              'Confirm replacing all data',
            ),
          ),
          content: Text(
            releaseText(
              c,
              'صدّر نسخة من بياناتك الحالية أولاً. بعد اختيار ملف صالح، ستحذف هذه العملية كل أهدافك وإجراءاتك وسجل تقدمك الحالي. لا يمكن التراجع إلا باستيراد نسخة أخرى. النسخة القديمة بدون إعدادات ستُبقي إعدادات التطبيق الحالية.',
              'Export your current data first. Once a valid backup is selected, this removes every current goal, action and progress record. Undo requires another backup. An older backup without app preferences keeps your current preferences.',
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: PlanningStyle.accent(context),
              ),
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.l10n.cancel),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: PlanningStyle.accent(context),
              ),
              onPressed: () => Navigator.pop(c, true),
              child: Text(
                releaseText(c, 'أوافق، استبدل الكل', 'Replace everything'),
              ),
            ),
          ],
        ),
      );
      if (sure != true || !mounted) return;
    }
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      final String source;
      if (paste) {
        final controller = TextEditingController();
        String? text;
        try {
          if (!mounted) return;
          text = await showDialog<String>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: Theme.of(context).colorScheme.surface,
              surfaceTintColor: Colors.transparent,
              shape: PlanningStyle.shape(context),
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              title: Text(l10n.importBackupText),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: TextField(
                    controller: controller,
                    minLines: 4,
                    maxLines: 9,
                    keyboardType: TextInputType.multiline,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(hintText: l10n.pasteBackupHint),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: PlanningStyle.accent(context),
                  ),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.cancel),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: PlanningStyle.accent(context),
                  ),
                  onPressed: () =>
                      Navigator.pop(dialogContext, controller.text),
                  child: Text(l10n.importData),
                ),
              ],
            ),
          );
          // Let the route's closing animation detach the TextField first.
          await Future<void>.delayed(const Duration(milliseconds: 300));
        } finally {
          controller.dispose();
        }
        if (text == null) return;
        source = text;
      } else {
        final picked = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['json'],
        );
        if (picked == null) return;
        final path = picked.path;
        if (path == null) throw FormatException(l10n.couldNotReadFile);
        source = await File(path).readAsString();
      }
      final result = await _service.importJson(source, replaceAll: replaceAll);
      if (!mounted) return;
      try {
        await context.read<ThemeCubit>().load();
      } catch (_) {}
      if (!mounted) return;
      try {
        await context.read<LocaleCubit>().load();
      } catch (_) {}
      await notificationService.syncOnLaunch();
      if (!mounted) {
        return;
      }
      await context.read<GoalCubit>().loadGoals();
      if (!mounted) {
        return;
      }
      await context.read<DailyActionCubit>().loadToday();
      if (!mounted) {
        return;
      }
      widget.onRestored?.call();
      AppSnakbars.showSuccess(
        context,
        message: result.preferencesPending
            ? releaseText(
                context,
                'تمت استعادة البيانات. استعادة الإعدادات معلقة؛ أعد تشغيل التطبيق للمحاولة مجدداً.',
                'Data restored. Preference restore is pending; restart to retry.',
              )
            : context.l10n.importedCounts(
                result.goalsImported,
                result.actionsImported,
              ),
      );
    } on FormatException catch (error) {
      if (mounted) {
        AppSnakbars.showError(
          context,
          message: context.l10n.importFailed(error.message),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        AppSnakbars.showError(
          context,
          message: context.l10n.importFailed('$error'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }
}
