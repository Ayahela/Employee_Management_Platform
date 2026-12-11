import 'package:flutter/material.dart';

class PunchState {
  final ValueNotifier<Color> color = ValueNotifier(const Color(0xFF4F46E5));
  final ValueNotifier<bool> enabled = ValueNotifier(true);
  final ValueNotifier<bool> busy = ValueNotifier(false);
  final ValueNotifier<String> label = ValueNotifier('Tap to check in');

  Future<void> Function()? onPunch;

  void dispose() {
    color.dispose();
    enabled.dispose();
    busy.dispose();
    label.dispose();
  }
}

final punchState = PunchState();