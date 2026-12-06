import 'package:battlelingual/core/components/app_image_button.dart';
import 'package:battlelingual/core/constants/asset_paths.dart';
import 'package:flutter/widgets.dart';

class AppBackButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const AppBackButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return AppImageButton(
      imagePath: AssetPaths.backButton,
      onPressed: onPressed ?? () => Navigator.of(context).pop(),
    );
  }
}
