import 'dart:async';
import 'dart:ui';

import 'package:jni/jni.dart';
import 'package:jni_flutter/jni_flutter.dart' as jni_flutter;

import 'third_party/android_bindings.g.dart';

/// Runs [body] with the best available Android [Context]: the current Activity when there is one
/// (Credential Manager needs it to show its UI), otherwise the application context.
///
/// `jni_flutter` only allows the Activity to be read on the platform thread and used synchronously,
/// so [body] must not await before it has finished using the context. This relies on Flutter's
/// merged platform/UI thread (the default on Android since Flutter 3.29); apps that opt out with
/// `io.flutter.embedding.android.DisableMergedPlatformUIThread` are not supported.
T withContext<T>(T Function(Context context, {required bool isActivity}) body) {
  final engineId = PlatformDispatcher.instance.engineId;
  final activity = engineId == null ? null : jni_flutter.androidActivity(engineId);
  // Both getters hand back a fresh global reference, so it is released once [body] is done.
  final context = (activity ?? jni_flutter.androidApplicationContext).as(Context.type, releaseOriginal: true);
  try {
    return body(context, isActivity: activity != null);
  } finally {
    context.release();
  }
}

/// Bridges a Jetpack `CredentialManagerCallback` into a Dart [Future].
///
/// [start] receives the callback (plus a main-thread [Executor]) and kicks off the native call.
/// On success the future completes with the result, which the caller owns and must release. On
/// failure [mapError] converts the Java exception while it is still valid; the future then fails
/// with whatever [mapError] returned.
Future<R?> awaitCredentialCallback<R extends JObject?, E extends JObject>(
  void Function(Context context, Executor executor, CredentialManagerCallback<R, E> callback) start, {
  required Object Function(E error) mapError,
}) {
  final completer = Completer<R?>();
  final callback = CredentialManagerCallback<R, E>.implement(
    $CredentialManagerCallback<R, E>(
      onResult: (result) {
        if (completer.isCompleted) {
          result?.release();
          return;
        }
        completer.complete(result);
      },
      onResult$async: true,
      onError: (error) {
        if (completer.isCompleted) return;
        try {
          completer.completeError(mapError(error));
        } finally {
          error.release();
        }
      },
      onError$async: true,
    ),
  );
  try {
    withContext((context, {required isActivity}) {
      final executor = ContextCompat.getMainExecutor(context);
      try {
        start(context, executor, callback);
      } finally {
        executor.release();
      }
    });
  } catch (e, st) {
    if (!completer.isCompleted) completer.completeError(e, st);
  }
  return completer.future.whenComplete(callback.release);
}

/// Converts a nullable Java string to Dart, releasing it.
String? dartString(JString? value) => value?.toDartString(releaseOriginal: true);
