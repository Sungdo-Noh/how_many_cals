// File description: Common logo widget for displaying the app brand asset. It keeps logo sizing and image
// loading consistent wherever the brand appears.

import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final BoxFit fit;

  const AppLogo({super.key, required this.size, this.fit = BoxFit.contain});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/logo/logo.png',
      width: size,
      height: size,
      fit: fit,
      semanticLabel: 'HowManyCals logo',
    );
  }
}
