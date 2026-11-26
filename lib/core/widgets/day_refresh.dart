import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

class DayRefresh extends StatefulWidget {
  const DayRefresh({super.key, required this.child, this.now = DateTime.now});
  final Widget child;
  final DateTime Function() now;
  @override
  State<DayRefresh> createState() => DayRefreshState();
}

class DayRefreshState extends State<DayRefresh> with WidgetsBindingObserver {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final now = widget.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(next.difference(now) + const Duration(seconds: 1), () {
      _refresh();
      _schedule();
    });
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    await context.read<DailyActionCubit>().loadToday();
    if (mounted) await context.read<GoalCubit>().loadGoals();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
      _schedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
