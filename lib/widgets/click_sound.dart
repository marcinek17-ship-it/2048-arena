import 'dart:async';

import 'package:flutter/material.dart';

import '../services/sound_effects.dart';

VoidCallback? withClickSound(VoidCallback? action) {
  if (action == null) return null;

  return () {
    unawaited(SoundEffects.playButtonClick());
    action();
  };
}

ValueChanged<T>? withClickSoundValue<T>(ValueChanged<T>? action) {
  if (action == null) return null;

  return (value) {
    unawaited(SoundEffects.playButtonClick());
    action(value);
  };
}
