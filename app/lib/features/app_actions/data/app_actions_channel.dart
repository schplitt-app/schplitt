import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/features/app_actions/data/app_actions.dart';

/// Answers the platform's app actions (ADR 0012) on the channel
/// `de.schepel.schplitt/app_actions`: Android's AppFunctions and iOS's App
/// Intents call [AppActions] through it. Says `ready` once it listens,
/// so calls that started the app wait until then.
class AppActionsChannel {
  AppActionsChannel(this._actions, {MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(name);

  static const name = 'de.schepel.schplitt/app_actions';

  final AppActions _actions;
  final MethodChannel _channel;

  Future<void> listen() async {
    _channel.setMethodCallHandler(handle);
    try {
      await _channel.invokeMethod<void>('ready');
    } on MissingPluginException {
      // Platforms without the native side, such as tests.
    }
  }

  /// One call; errors become [PlatformException]s with the action's code.
  Future<Object?> handle(MethodCall call) async {
    final arguments = switch (call.arguments) {
      final Map<Object?, Object?> map => map,
      _ => const <Object?, Object?>{},
    };
    String? text(String key) => arguments[key] as String?;
    try {
      return switch (call.method) {
        'listGroups' => await _actions.listGroups(),
        'getBalance' => await _actions.getBalance(group: text('group')),
        'addExpense' => await _actions.addExpense(
          group: text('group'),
          title: text('title') ?? '',
          amount: text('amount') ?? '',
          currency: text('currency'),
          note: text('note'),
        ),
        _ => throw MissingPluginException(call.method),
      };
    } on AppActionException catch (error) {
      throw PlatformException(code: error.code, message: error.message);
    }
  }
}

/// Listens as soon as it is read; `main` reads it before the first frame,
/// which never comes when an action starts the app without a window.
final appActionsChannelProvider = Provider<AppActionsChannel>((ref) {
  final channel = AppActionsChannel(ref.read(appActionsProvider));
  unawaited(channel.listen());
  return channel;
});
