import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ScanStep { front, backPrompt, back, done }

class ScanState {
  final bool isBusy;
  final ScanStep step;
  final File? frontImage;
  final File? backImage;

  const ScanState({
    required this.isBusy,
    required this.step,
    required this.frontImage,
    required this.backImage,
  });

  ScanState copyWith({
    bool? isBusy,
    ScanStep? step,
    File? frontImage,
    File? backImage,
  }) {
    return ScanState(
      isBusy: isBusy ?? this.isBusy,
      step: step ?? this.step,
      frontImage: frontImage ?? this.frontImage,
      backImage: backImage ?? this.backImage,
    );
  }
}

class ScanController extends StateNotifier<ScanState> {
  ScanController()
      : super(const ScanState(
          isBusy: false,
          step: ScanStep.front,
          frontImage: null,
          backImage: null,
        ));

  void setFront(File file) {
    state = state.copyWith(frontImage: file, step: ScanStep.backPrompt);
  }

  void setBack(File file) {
    state = state.copyWith(backImage: file, step: ScanStep.done);
  }

  void skipBack() {
    state = state.copyWith(step: ScanStep.done);
  }

  void retakeFront() {
    state = state.copyWith(frontImage: null, backImage: null, step: ScanStep.front);
  }

  void retakeBack() {
    state = state.copyWith(backImage: null, step: ScanStep.back);
  }

  void startBackCapture() {
    state = state.copyWith(step: ScanStep.back);
  }
}

final scanProvider = StateNotifierProvider<ScanController, ScanState>((ref) {
  return ScanController();
});

