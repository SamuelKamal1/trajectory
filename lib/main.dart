import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OnboardingPrefs.init();

  runApp(const TrajectoryApp());
}

class TrajectoryApp extends StatelessWidget {
  const TrajectoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<GoalCubit>(create: (_) => GoalCubit()..loadGoals()),
        BlocProvider<DailyActionCubit>(
          create: (_) => DailyActionCubit()..loadToday(),
        ),
      ],
      child: MaterialApp.router(routerConfig: AppRouter.router),
    );
  }
}
