class OnboardingState {
  const OnboardingState({this.currentIndex = 0});

  final int currentIndex;

  OnboardingState copyWith({int? currentIndex}) {
    return OnboardingState(currentIndex: currentIndex ?? this.currentIndex);
  }
}
