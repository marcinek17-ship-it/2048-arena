import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SoundEffects {
  static const String _soundEnabledKey = 'globalSoundEnabled_v1';
  static const String _effectsVolumeKey = 'globalEffectsVolume_v1';
  static const String _buttonClickAsset = 'assets/sounds/button_click.ogg';
  static const String _purchaseAsset = 'assets/sounds/buy.wav';
  static const String _collectAsset = 'assets/sounds/collect.wav';
  static const String _bombAsset = 'assets/sounds/bomb.wav';
  static const String _wheelSpinAsset = 'assets/sounds/spinning.ogg';

  static final Map<String, AudioPlayer> _players = {};
  static final AudioPlayer _wheelSpinPlayer = AudioPlayer();
  static final Set<String> _preparedAssets = {};
  static final Set<String> _preparingAssets = {};

  static bool? _soundEnabledCache;
  static double? _effectsVolumeCache;
  static bool _wheelSpinPrepared = false;
  static bool _wheelSpinPreparing = false;

  static void updateSoundEnabled(bool enabled) {
    _soundEnabledCache = enabled;
    if (!enabled) {
      unawaited(stopWheelSpin());
    }
  }

  static void updateEffectsVolume(double volume) {
    final clampedVolume = volume.clamp(0.0, 1.0);
    _effectsVolumeCache = clampedVolume;
    for (final player in _players.values) {
      unawaited(player.setVolume(clampedVolume));
    }
    unawaited(_wheelSpinPlayer.setVolume(clampedVolume));
  }

  static Future<double> getEffectsVolume() async {
    final cached = _effectsVolumeCache;
    if (cached != null) return cached;

    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_soundEnabledKey) ?? true;
    final volume = prefs.getDouble(_effectsVolumeKey) ?? (enabled ? 1.0 : 0.0);
    _effectsVolumeCache = volume.clamp(0.0, 1.0);
    return _effectsVolumeCache!;
  }

  static Future<bool> _isSoundEnabled() async {
    final cached = _soundEnabledCache;
    if (cached != null) return cached;

    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_soundEnabledKey) ?? true;
    _soundEnabledCache = enabled;
    return enabled;
  }

  static Future<void> playButtonClick() async {
    await _playAsset(_buttonClickAsset, 'button click');
  }

  static Future<void> playPurchase() async {
    await _playAsset(_purchaseAsset, 'purchase');
  }

  static Future<void> playCollect() async {
    await _playAsset(_collectAsset, 'collect');
  }

  static Future<void> playArenaWin() => _playAsset('assets/sounds/win.wav', 'arena win');
  static Future<void> playArenaLose() => _playAsset('assets/sounds/lose.mp3', 'arena lose');

  static Future<void> playBomb() async {
    await _playAsset(_bombAsset, 'bomb');
  }

  static Future<void> startWheelSpin() async {
    if (!await _isSoundEnabled()) return;
    final volume = await getEffectsVolume();
    if (volume <= 0) return;

    try {
      if (!_wheelSpinPrepared) {
        if (_wheelSpinPreparing) return;
        _wheelSpinPreparing = true;
        await _wheelSpinPlayer.setAsset(_wheelSpinAsset);
        await _wheelSpinPlayer.setLoopMode(LoopMode.one);
        await _wheelSpinPlayer.setVolume(volume);
        _wheelSpinPrepared = true;
        _wheelSpinPreparing = false;
      }

      await _wheelSpinPlayer.seek(Duration.zero);
      await _wheelSpinPlayer.setVolume(volume);
      unawaited(_wheelSpinPlayer.play());
    } catch (error) {
      _wheelSpinPrepared = false;
      _wheelSpinPreparing = false;
      if (kDebugMode) {
        print('SoundEffects: wheel spin failed: $error');
      }
    }
  }

  static Future<void> stopWheelSpin() async {
    try {
      await _wheelSpinPlayer.stop();
    } catch (error) {
      if (kDebugMode) {
        print('SoundEffects: wheel spin stop failed: $error');
      }
    }
  }

  static Future<void> _playAsset(String assetPath, String debugName) async {
    if (!await _isSoundEnabled()) return;
    final volume = await getEffectsVolume();
    if (volume <= 0) return;

    try {
      final player = _players.putIfAbsent(assetPath, AudioPlayer.new);
      if (!_preparedAssets.contains(assetPath)) {
        if (_preparingAssets.contains(assetPath)) return;
        _preparingAssets.add(assetPath);
        await player.setAsset(assetPath);
        _preparedAssets.add(assetPath);
        _preparingAssets.remove(assetPath);
      }

      await player.seek(Duration.zero);
      await player.setVolume(volume);
      unawaited(player.play());
    } catch (error) {
      _preparedAssets.remove(assetPath);
      _preparingAssets.remove(assetPath);
      if (kDebugMode) {
        print('SoundEffects: $debugName failed: $error');
      }
    }
  }
}
