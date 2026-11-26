import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/utils/image_cache.dart';

class LogoImage extends StatelessWidget {
  const LogoImage({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      height: 70,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(AppImageCache.logoAsset),
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        boxShadow: [
          BoxShadow(color: Colors.black26, offset: Offset.zero, blurRadius: 10),
        ],
      ),
    );
  }
}
