import 'package:flutter_riverpod/flutter_riverpod.dart';

class PrivacyPolicyState {
  final int currentPolicyIndex;
  final List<bool> policiesAgreed;

  PrivacyPolicyState({this.currentPolicyIndex = 0, List<bool>? policiesAgreed})
    : policiesAgreed = policiesAgreed ?? [false, false, false, false, false];

  PrivacyPolicyState copyWith({
    int? currentPolicyIndex,
    List<bool>? policiesAgreed,
  }) {
    return PrivacyPolicyState(
      currentPolicyIndex: currentPolicyIndex ?? this.currentPolicyIndex,
      policiesAgreed: policiesAgreed ?? this.policiesAgreed,
    );
  }

  bool get currentPolicyAgreed => policiesAgreed[currentPolicyIndex];
  bool get allPoliciesAgreed => policiesAgreed.every((agreed) => agreed);
}

class PrivacyPolicyNotifier extends StateNotifier<PrivacyPolicyState> {
  PrivacyPolicyNotifier() : super(PrivacyPolicyState());

  void toggleAgreement(bool value) {
    final updatedAgreements = List<bool>.from(state.policiesAgreed);
    updatedAgreements[state.currentPolicyIndex] = value;
    state = state.copyWith(policiesAgreed: updatedAgreements);
  }

  void nextPolicy() {
    if (state.currentPolicyIndex < 4) {
      state = state.copyWith(currentPolicyIndex: state.currentPolicyIndex + 1);
    }
  }

  void previousPolicy() {
    if (state.currentPolicyIndex > 0) {
      state = state.copyWith(currentPolicyIndex: state.currentPolicyIndex - 1);
    }
  }

  void reset() {
    state = PrivacyPolicyState();
  }
}

final privacyPolicyProvider =
    StateNotifierProvider<PrivacyPolicyNotifier, PrivacyPolicyState>(
      (ref) => PrivacyPolicyNotifier(),
    );
