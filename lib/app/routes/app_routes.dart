import 'package:battlelingual/features/achievements/screens/achievements_screen.dart';
import 'package:battlelingual/features/authentication/screens/sign_in_screen.dart';
import 'package:battlelingual/features/gameplay/screens/gameplay_screen.dart';
import 'package:battlelingual/features/gameplay/screens/topic_selection_screen.dart';
import 'package:battlelingual/features/library/screens/library_screen.dart';
import 'package:battlelingual/features/looby/screens/lobby_screen.dart';
import 'package:battlelingual/features/shop/screen/shop_screen.dart';
import 'package:battlelingual/features/splash/screens/splash_screen.dart';
import 'package:battlelingual/features/upgrade/screens/upgrade_screen.dart';
import 'package:flutter/material.dart';

class AppRoutes {
  AppRoutes._();
  static const String splash = '/';
  static const String signIn = '/sign-in';
  static const String lobby = '/lobby';
  static const String shop = '/shop';
  static const String achievements = '/achievements';
  static const String library = '/library';
  static const String upgrade = '/upgrade';
  static const String topicSelection = '/topics';
  static const String gameplay = '/gameplay';

  static Map<String, WidgetBuilder> routes = {
    splash: (context) => const SplashScreen(),
    signIn: (context) => const SignInScreen(),
    lobby: (context) => const LobbyScreen(),
    shop: (context) => const ShopScreen(),
    achievements: (context) => const AchievementsScreen(),
    library: (context) => const LibraryScreen(),
    upgrade: (context) => UpgradeScreen(),
    topicSelection: (context) => TopicSelectionScreen(),
    gameplay: (context) => GameplayScreen(),
  };
}
