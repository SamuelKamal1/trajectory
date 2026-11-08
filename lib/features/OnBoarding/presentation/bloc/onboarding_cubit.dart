import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/OnBoarding/presentation/bloc/onboarding_state.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit({required this.itemCount})
    : assert(itemCount > 0),
      super(const OnboardingState());

  final int itemCount;

  bool get isLastPage => state.currentIndex == itemCount - 1;

  void setPage(int index) {
    if (index >= 0 && index < itemCount) {
      emit(state.copyWith(currentIndex: index));
    }
  }
}
