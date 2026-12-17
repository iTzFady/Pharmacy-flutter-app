import 'package:flutter/material.dart';
import 'package:pharmacy/constants/app_constants.dart';
import 'package:pharmacy/theme/app_theme.dart';

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = SafeArea(
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(AppConstants.backgroundImage),
              fit: BoxFit.cover,
            ),
          ),
        ),
        if (isDark) ColoredBox(color: context.palette.overlay),
        Positioned.fill(child: content),
      ],
    );
  }
}
