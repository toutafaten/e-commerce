// lib/widgets/cart_icon_widget.dart

import 'package:flutter/material.dart';

class CartIconWidget extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isSmallScreen;
  final Color iconColor;
  final Color badgeColor;
  final double iconSize;

  const CartIconWidget({
    Key? key,
    required this.onPressed,
    this.isSmallScreen = false,
    this.iconColor = Colors.white,
    this.badgeColor = Colors.red,
    double? iconSize,
  }) : iconSize = iconSize ?? (isSmallScreen ? 20 : 24),
        super(key: key);

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        Icons.shopping_cart,
        color: iconColor,
        size: iconSize,
      ),
      onPressed: onPressed,
      tooltip: 'Shopping Cart',
    );
  }
}