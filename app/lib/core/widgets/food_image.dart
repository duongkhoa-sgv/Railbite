import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';

class FoodImage extends StatelessWidget {
  const FoodImage({super.key, required this.url, this.height = 160});
  final String? url;
  final double height;

  static String resolveUrl(String url) {
    if (url.startsWith('/')) {
      final origin = AppConfig.apiBaseUrl.replaceFirst(RegExp(r'/api/v1$'), '');
      return '$origin$url';
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    Widget fallback() => SizedBox(
      height: height,
      child: const Center(child: Icon(Icons.restaurant, size: 48)),
    );
    if (url == null || url!.isEmpty) return fallback();
    return Image.network(
      resolveUrl(url!),
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, error, stack) => fallback(),
    );
  }
}
