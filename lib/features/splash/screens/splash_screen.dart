import 'package:battlelingual/app/routes/app_routes.dart';
import 'package:battlelingual/core/services/game_state_service.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

import '../widgets/splash_background.dart';
import '../widgets/splash_logo.dart';
import '../widgets/splash_loading_section.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double loadingProgress = 0.0;
  String loadingStatus = 'Preparing BattleLingual...';

  final List<String> loadingMessages = [
    'Loading game resources...',
    'Checking saved progress on your phone...',
    'Preparing Spanish lessons & audio...',
    'Preparing battle arenas...',
    'Ready to play!',
  ];

  @override
  void initState() {
    super.initState();
    _loadApp();
  }

  Future<void> _loadApp() async {
    final initFuture = GameStateService.instance.initialize();
    for (int i = 0; i < loadingMessages.length; i++) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      setState(() {
        loadingProgress = (i + 1) / loadingMessages.length;
        loadingStatus = loadingMessages[i];
      });
    }

    await initFuture;
    await Future.delayed(const Duration(milliseconds: 250));

    if (!mounted) return;

    _navigateAfterLoading();
  }

  void _navigateAfterLoading() {
    final nextRoute = GameStateService.instance.isSignedIn
        ? AppRoutes.lobby
        : AppRoutes.signIn;
    Navigator.pushReplacementNamed(context, nextRoute);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [

          // game background
          const SplashBackground(),

          SafeArea(
            child: Stack(
              children: [
                // game logo
                Positioned(
                  top: ResponsiveUtils.width(context, 15),
                  left: 0,
                  right: 0,
                  height: ResponsiveUtils.height(context, 100),
                  child: const SplashLogo(),
                ),

                Positioned(
                  left: ResponsiveUtils.width(context, 50),
                  right: ResponsiveUtils.width(context, 50),
                  bottom: ResponsiveUtils.width(context, 10),
                  child: SplashLoadingSection(
                    progress: loadingProgress,
                    status: loadingStatus,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
