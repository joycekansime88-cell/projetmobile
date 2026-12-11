import 'dart:io';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

class ProductImage extends StatelessWidget {
  final String? path;
  final double size;
  final BorderRadius? borderRadius;

  const ProductImage({super.key, this.path, this.size = 80, this.borderRadius});

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(12);
    Widget child;

    if (path != null && path!.isNotEmpty && File(path!).existsSync()) {
      child = Image.file(
        File(path!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    } else {
      child = _placeholder();
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.08),
      child: const Center(
        child: Icon(Icons.local_pizza, color: AppColors.primary, size: 36),
      ),
    );
  }
}
