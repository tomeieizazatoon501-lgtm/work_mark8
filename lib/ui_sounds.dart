import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class UiSoundObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute != null) unawaited(UiSounds.screenOpened());
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (previousRoute != null) unawaited(UiSounds.screenClosed());
  }
}

abstract final class UiSounds {
  static final AudioPlayer _player = AudioPlayer();

  static Future<void> tap() => _play('ui_tap.wav', 0.16);

  static Future<void> screenOpened() => _play('ui_open.wav', 0.2);

  static Future<void> screenClosed() => _play('ui_back.wav', 0.2);

  static Future<void> _play(String fileName, double volume) async {
    try {
      await _player.play(AssetSource('audio/$fileName'), volume: volume);
    } on AudioPlayerException catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'UI sounds',
          context: ErrorDescription('while playing $fileName'),
        ),
      );
    } on MissingPluginException catch (error) {
      debugPrint('UI sound plugin is unavailable: $error');
    }
  }
}
