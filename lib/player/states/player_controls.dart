import 'dart:math';

import 'package:bloc/bloc.dart';
import 'package:clipious/player/models/media_event.dart';
import 'package:clipious/player/states/interfaces/media_player.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:logging/logging.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../../globals.dart';
import '../../main.dart';
import 'player.dart';

part 'player_controls.freezed.dart';

final log = Logger('PlayerControlControllers');

class PlayerControlsCubit extends Cubit<PlayerControlsState> {
  static int _nextInstanceId = 0;
  static const _debounceNames = [
    'controls-hide',
    'sponsor-blocked',
    'fast-forward',
    'fast-rewind',
    'prevent-controls-showing',
  ];

  final PlayerCubit player;
  final int _instanceId = _nextInstanceId++;
  int _brightnessGesture = 0;
  int _brightnessOperation = 0;
  Future<void>? _brightnessInitialization;
  int _volumeGesture = 0;
  int _volumeOperation = 0;
  Future<void>? _volumeInitialization;

  PlayerControlsCubit(super.initialState, this.player) {
    onReady();
  }

  @override
  Future<void> close() {
    _brightnessGesture++;
    _brightnessOperation++;
    _brightnessInitialization = null;
    _volumeGesture++;
    _volumeOperation++;
    _volumeInitialization = null;
    for (final name in _debounceNames) {
      EasyDebounce.cancel(_debounceTag(name));
    }
    return super.close();
  }

  String _debounceTag(String name) => 'player-controls-$_instanceId-$name';

  void _debounce(String name, Duration duration, VoidCallback callback) {
    if (isClosed) return;
    EasyDebounce.debounce(_debounceTag(name), duration, () {
      if (!isClosed) callback();
    });
  }

  void onReady() {
    log.fine("Controls ready!");

    emit(state.copyWith(
        duration: player.duration,
        muted: player.state.muted,
        fullScreenState: player.state.fullScreenState));
    showControls();
  }

  onStreamEvent(MediaEvent event) {
    if (isClosed) return;
    log.fine('Event: ${event.state}, ${event.type}');
    switch (event.state) {
      case MediaState.buffering:
        setBuffer(event.value ?? Duration.zero);
        break;
      case MediaState.loading:
        emit(state.copyWith(buffering: true));
        break;
      case MediaState.ready:
        // showControls();
        break;
      case MediaState.error:
        hideControls();
        setErrored();
        break;
      default:
        break;
    }

    switch (event.type) {
      case MediaEventType.miniDisplayChanged:
        hideControls();
        break;
      case MediaEventType.progress:
        if (!state.draggingPositionSlider) {
          emit(state.copyWith(
              position: event.value, buffering: false, errored: false));
        }
        break;
      case MediaEventType.seek:
        hideControlsDebounce();
        break;
      case MediaEventType.fullScreenChanged:
        setFullScreenState(event.value);
        break;
      case MediaEventType.volumeChanged:
        setMuted(!event.value);
        break;
      case MediaEventType.durationChanged:
        setDuration(event.value);
        break;
      case MediaEventType.bufferChanged:
        setBuffer(event.value);
        break;
      case MediaEventType.pause:
      case MediaEventType.play:
        emit(state.copyWith());
        break;
      case MediaEventType.sponsorSkipped:
        emit(state.copyWith(showSponsorBlocked: true));
        _debounce(
            'sponsor-blocked',
            (animationDuration * 2) + const Duration(seconds: 1),
            () {
          emit(state.copyWith(showSponsorBlocked: false));
        });
      default:
        break;
    }
  }

  void setErrored() {
    emit(state.copyWith(errored: true));
  }

  @override
  emit(PlayerControlsState state) {
    super.emit(state);
  }

  void hideControls() {
    if (isClosed) return;
    // we don't want the controls to disappear if we're dragging the position slider
    if (!state.draggingPositionSlider) {
      emit(state.copyWith(displayControls: false));
      log.info("Hiding controls ${state.displayControls}");
    } else {
      hideControlsDebounce();
    }
  }

  void hideControlsDebounce() {
    _debounce(
      'controls-hide',
      const Duration(seconds: 3),
      hideControls,
    );
  }

  void showControls() {
    if (isClosed) return;
    if (isTv || !player.state.isMini && !state.justDoubleTappedSkip) {
      emit(state.copyWith(displayControls: true));
    }
    hideControlsDebounce();
  }

  void onScrubbed(double value) {
    Duration seekTo = Duration(milliseconds: value.toInt());
    player.seek(seekTo);
    emit(state.copyWith(position: seekTo, draggingPositionSlider: false));
    hideControlsDebounce();
  }

  void onScrubDrag(double value) {
    Duration seekTo = Duration(milliseconds: value.toInt());
    emit(state.copyWith(position: seekTo, draggingPositionSlider: true));
  }

  void cancelScrub() {
    if (isClosed || !state.draggingPositionSlider) return;
    emit(state.copyWith(
        position: player.state.position, draggingPositionSlider: false));
    hideControlsDebounce();
  }

  void setPlaybackSpeed(double d) {
    player.setSpeed(d);
  }

  void removeError() {
    emit(state.copyWith(errored: false));
  }

  setDuration(Duration duration) {
    emit(state.copyWith(duration: duration));
  }

  setFullScreenState(FullScreenState fsState) {
    emit(state.copyWith(fullScreenState: fsState));
  }

  setMuted(bool muted) {
    emit(state.copyWith(muted: muted));
  }

  setBuffer(Duration buffer) {
    emit(state.copyWith(buffer: buffer));
  }

  void doubleTapFastForward() {
    if (isClosed) return;
    player.fastForward();
    emit(state.copyWith(
        doubleTapFastForwardedOpacity: 1, justDoubleTappedSkip: true));
    _debounce('fast-forward', const Duration(milliseconds: 250), () {
      emit(state.copyWith(doubleTapFastForwardedOpacity: 0));
    });
    // we prevent controls showing to avoid issues where if hte user taps 3 times it will show the controls right after
    _debounce('prevent-controls-showing', const Duration(seconds: 1), () {
      emit(state.copyWith(justDoubleTappedSkip: false));
    });
  }

  void doubleTapRewind() {
    if (isClosed) return;
    player.rewind();
    emit(state.copyWith(
        doubleTapRewindedOpacity: 1, justDoubleTappedSkip: true));
    _debounce('fast-rewind', const Duration(milliseconds: 250), () {
      emit(state.copyWith(doubleTapRewindedOpacity: 0));
    });
    _debounce('prevent-controls-showing', const Duration(seconds: 1), () {
      // we prevent controls showing to avoid issues where if hte user taps 3 times it will show the controls right after
      emit(state.copyWith(justDoubleTappedSkip: false));
    });
  }

  Future<void> startBrightnessAdjustments(DragStartDetails details) {
    if (isClosed) return Future<void>.value();
    final gesture = ++_brightnessGesture;
    _brightnessOperation++;
    final initialization = _initializeBrightnessAdjustments(details, gesture);
    _brightnessInitialization = initialization;
    return initialization;
  }

  Future<void> _initializeBrightnessAdjustments(
      DragStartDetails details, int gesture) async {
    final currentBrightness = await ScreenBrightness().current;
    if (isClosed || gesture != _brightnessGesture) return;
    emit(state.copyWith(
        systemBrightness: currentBrightness,
        screenControlStartValue: currentBrightness,
        screenControlStart: details.localPosition.dy));
  }

  Future<void> updateBrightness(
      DragUpdateDetails details, BoxConstraints constraints) async {
    if (isClosed) return;
    final gesture = _brightnessGesture;
    final operation = ++_brightnessOperation;
    await _brightnessInitialization;
    if (isClosed ||
        gesture != _brightnessGesture ||
        operation != _brightnessOperation) {
      return;
    }

    // percentage of the screen we moved since we started dragging
    double movedBy = (state.screenControlStart - details.localPosition.dy) /
        constraints.maxHeight;

    if (movedBy.abs() > 0.05 || state.showBrightnessSlider) {
      double screenBrightness =
          min(1, max(0, state.screenControlStartValue + movedBy));

      await ScreenBrightness().setScreenBrightness(screenBrightness);
      if (isClosed ||
          gesture != _brightnessGesture ||
          operation != _brightnessOperation) {
        return;
      }
      emit(state.copyWith(
          systemBrightness: screenBrightness, showBrightnessSlider: true));
    }
  }

  void stopBrightnessAdjustments() {
    if (isClosed) return;
    _brightnessGesture++;
    _brightnessOperation++;
    _brightnessInitialization = null;
    emit(state.copyWith(showBrightnessSlider: false, screenControlStart: 0));
  }

  Future<void> startVolumeAdjustments(DragStartDetails details) {
    if (isClosed) return Future<void>.value();
    final gesture = ++_volumeGesture;
    _volumeOperation++;
    final initialization = _initializeVolumeAdjustments(details, gesture);
    _volumeInitialization = initialization;
    return initialization;
  }

  Future<void> _initializeVolumeAdjustments(
      DragStartDetails details, int gesture) async {
    await FlutterVolumeController.updateShowSystemUI(false);
    if (isClosed || gesture != _volumeGesture) return;
    final currentVolume = await FlutterVolumeController.getVolume();
    if (isClosed || gesture != _volumeGesture) return;
    emit(state.copyWith(
        systemVolume: currentVolume ?? 0,
        screenControlStartValue: currentVolume ?? 0,
        screenControlStart: details.localPosition.dy));
  }

  Future<void> updateVolume(
      DragUpdateDetails details, BoxConstraints constraints) async {
    if (isClosed) return;
    final gesture = _volumeGesture;
    final operation = ++_volumeOperation;
    await _volumeInitialization;
    if (isClosed ||
        gesture != _volumeGesture ||
        operation != _volumeOperation) {
      return;
    }

    // Set upper and lower bounds (75% of the screen for full volume, bottom 25% for zero volume)
    // percentage of the screen we moved since we started dragging
    double movedBy = (state.screenControlStart - details.localPosition.dy) /
        constraints.maxHeight;

    if (movedBy.abs() > 0.05 || state.showVolumeSlider) {
      double volume = min(1, max(0, state.screenControlStartValue + movedBy));

      await FlutterVolumeController.setVolume(volume);
      if (isClosed ||
          gesture != _volumeGesture ||
          operation != _volumeOperation) {
        return;
      }
      emit(state.copyWith(systemVolume: volume, showVolumeSlider: true));
    }
  }

  void stopVolumeAdjustments() {
    if (isClosed) return;
    _volumeGesture++;
    _volumeOperation++;
    _volumeInitialization = null;
    emit(state.copyWith(showVolumeSlider: false));
  }
}

@freezed
sealed class PlayerControlsState with _$PlayerControlsState {
  const factory PlayerControlsState(
      {@Default(false) bool errored,
      @Default(Duration.zero) Duration position,
      @Default(Duration(seconds: 1)) Duration duration,
      @Default(Duration.zero) Duration buffer,
      @Default(FullScreenState.notFullScreen) FullScreenState fullScreenState,
      @Default(false) bool displayControls,
      @Default(false) bool muted,
      @Default(false) bool buffering,
      @Default(false) bool draggingPositionSlider,
      @Default(0) double doubleTapFastForwardedOpacity,
      @Default(0) double doubleTapRewindedOpacity,
      @Default(false) bool justDoubleTappedSkip,
      @Default(false) bool showSponsorBlocked,
      @Default(0) double screenControlStart,
      @Default(0) double screenControlStartValue,
      // system setting adjustments
      @Default(false) bool showBrightnessSlider,
      @Default(0) double systemBrightness,
      @Default(false) bool showVolumeSlider,
      @Default(0) double systemVolume}) = _PlayercontrolsState;
}
