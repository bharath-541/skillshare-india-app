import 'package:flutter/material.dart';

import '../providers/app_provider.dart';
import '../screens/auth/account_screen.dart';
import '../widgets/components.dart';

Future<bool> runAction(
  BuildContext context,
  AppStore store,
  Future<bool> Function() action, {
  String? success,
}) async {
  if (store.initializing) {
    toast(context, 'Connecting to your account. Please wait.');
    return false;
  }
  if (!store.signedIn) {
    await showAccount(context, store);
    if (!store.signedIn || !context.mounted) return false;
  }
  final ok = await action();
  if (context.mounted) {
    if (!ok) {
      toast(context, store.persistenceError ?? 'Please wait and try again.');
    } else if (success != null) {
      toast(context, success);
    }
  }
  return ok;
}
