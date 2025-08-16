// lib/widgets/right_diagonal_clipper.dart
import 'package:flutter/material.dart';

class RightDiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..moveTo(size.width, 0) // Start at top-right
      ..lineTo(size.width, size.height * 0.7) // Go down
      ..lineTo(0, size.height * 0.4) // Diagonal line to the left
      ..lineTo(0, 0) // Go up to top-left
      ..close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) {
    return false;
  }
}