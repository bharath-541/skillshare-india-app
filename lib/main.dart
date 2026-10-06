import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'providers/app_provider.dart';
import 'widgets/app_shell.dart';
import 'config/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  runApp(SkillshareApp(store: store));
  unawaited(store.load());
}

class SkillshareApp extends StatefulWidget {
  final AppStore store;
  const SkillshareApp({super.key, required this.store});
  @override
  State<SkillshareApp> createState() => _SkillshareAppState();
}

class _SkillshareAppState extends State<SkillshareApp> {
  late final SemanticsHandle semantics;
  @override
  void initState() {
    super.initState();
    semantics = SemanticsBinding.instance.ensureSemantics();
  }

  @override
  void dispose() {
    semantics.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Skillshare India • Create something new',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: AppShell(store: widget.store),
  );
}
