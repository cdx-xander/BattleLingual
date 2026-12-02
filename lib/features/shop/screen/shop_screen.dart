import 'package:battlelingual/core/components/app_back_button.dart';
import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/utils/responsive_utils.dart';
import 'package:battlelingual/features/looby/widgets/lobby_background.dart';
import 'package:flutter/material.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // BACKGROUND
        const LobbyBackground(),

        Positioned(
          top: ResponsiveUtils.height(context, 20),
          left: ResponsiveUtils.width(context, 30),
          width: ResponsiveUtils.width(context, 100),
          child: AppBackButton(),
        ),
      ],
    );
  }
}
