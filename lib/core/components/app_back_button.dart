import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:flutter/widgets.dart';

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppImageButton(
      imagePath: AssetPaths.backButton,
      onPressed: () {
        Navigator.of(context).pop();
      },
    );
  }
}
