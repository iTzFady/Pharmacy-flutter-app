import 'package:flutter/material.dart';
import 'package:pharmacy/constants/app_constants.dart';

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(AppConstants.backgroundImage),
          fit: BoxFit.cover,
        ),
      ),
      child: SafeArea(
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}
