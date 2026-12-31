import 'package:flutter/material.dart';

class PlayfulIcon extends StatelessWidget {
  const PlayfulIcon({
    super.key,
    required this.icon,
    this.background,
    this.foreground,
    this.size = 48,
    this.iconSize = 26,
  });

  final IconData icon;
  final Color? background;
  final Color? foreground;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? scheme.secondaryContainer,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        color: foreground ?? scheme.onSecondaryContainer,
        size: iconSize,
      ),
    );
  }
}
