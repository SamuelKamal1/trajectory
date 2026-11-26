import 'package:trajectory/core/widgets/day_refresh.dart';
import 'package:trajectory/core/backup/backup_preferences.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/notifications/notification_service.dart';
import 'package:trajectory/l10n/app_localizations.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final restoreDb = GoalDatabase();
  try {
    await BackupPreferences.replay(await restoreDb.database);
  } catch (_) {
    /* journal retained; Settings import can retry */
  } finally {
    await restoreDb.close();
  }
  await OnboardingPrefs.init();
  // Date symbols for localized short dates (Arabic month names).
  await initializeDateFormatting('ar');
  await notificationService.syncOnLaunch();

  runApp(const TrajectoryApp());
}

class TrajectoryApp extends StatelessWidget {
  const TrajectoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()..load()),
        BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()..load()),
        BlocProvider<GoalCubit>(create: (_) => GoalCubit()..loadGoals()),
        BlocProvider<DailyActionCubit>(
          create: (_) => DailyActionCubit()..loadToday(),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<DailyActionCubit, DailyActionState>(
            listener: (_, state) {
              if (state.status == DailyActionStatusState.loaded) {
                notificationService.syncOnLaunch();
              }
            },
          ),
          BlocListener<GoalCubit, GoalState>(
            listener: (_, state) {
              if (state.status == GoalStatusState.loaded) {
                notificationService.syncOnLaunch();
              }
            },
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return BlocBuilder<LocaleCubit, Locale?>(
              builder: (context, locale) {
                return const DayRefresh(child: _AppRouterView());
              },
            );
          },
        ),
      ),
    );
  }
}

class _AppRouterView extends StatelessWidget {
  const _AppRouterView();
  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state;
    final locale = context.watch<LocaleCubit>().state;
    return MaterialApp.router(
      routerConfig: AppRouter.router,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: LocaleCubit.supported,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
