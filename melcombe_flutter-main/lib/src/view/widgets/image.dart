import 'package:flutter/material.dart';

class AppImage extends StatelessWidget {
  final String imagePath;
  final double? size;
  final Color? color;
  final BoxFit? fit;

  const AppImage(this.imagePath, {super.key, this.size, this.color, this.fit});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      imagePath,
      width: size,
      height: size,
      color: color,
      fit: fit,
    );
  }
}
