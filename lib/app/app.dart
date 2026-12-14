import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/app/theme/app_theme.dart';
import 'package:battlelingual/core/services/audio_service.dart';
import 'package:flutter/material.dart';

class BattleLingualApp extends StatefulWidget {
  final Widget? home;

  const BattleLingualApp({super.key, this.home});

  @override
  State<BattleLingualApp> createState() => _BattleLingualAppState();
}

class _BattleLingualAppState extends State<BattleLingualApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    AudioService.instance.handleAppLifecycleState(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.home != null) {
      return MaterialApp(
        title: 'BattleLingual',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: widget.home,
      );
    }
    return MaterialApp(
      title: 'BattleLingual',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
    );
  }
}