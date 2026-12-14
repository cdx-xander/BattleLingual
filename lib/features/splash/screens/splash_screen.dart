import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/splash/controller/splash_controller.dart';
import 'package:flutter/material.dart';

import '../widgets/splash_background.dart';
import '../widgets/splash_loading_section.dart';
import '../widgets/splash_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final SplashController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SplashController();
    _startApp();
  }

  Future<void> _startApp() async {
    final nextRoute = await _controller.runStartupSequence();
    if (!mounted || nextRoute == null) return;
    Navigator.pushReplacementNamed(context, nextRoute);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SplashBackground(),
          SafeArea(
            child: Padding(
              padding: ResponsiveUtils.paddingSymmetric(
                context,
                horizontal: 32,
                vertical: 16,
              ),
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) {
                  return Column(
                    children: [
                      SizedBox(
                        height: ResponsiveUtils.height(context, 108),
                        child: const SplashLogo(),
                      ),
                      const Spacer(),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: ResponsiveUtils.width(context, 540),
                        ),
                        child: SplashLoadingSection(
                          progress: _controller.loadingProgress,
                          status: _controller.loadingStatus,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
