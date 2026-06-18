// File description: Shared page transition helper for app navigation. It gives GoRouter pages a consistent
// animation style when moving between screens.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const _pageTransitionDuration = Duration(milliseconds: 220);
const _reversePageTransitionDuration = Duration(milliseconds: 170);

CustomTransitionPage<T> appTransitionPage<T>({
  required Widget child,
  LocalKey? key,
  String? name,
  Object? arguments,
  String? restorationId,
}) {
  return CustomTransitionPage<T>(
    key: key,
    name: name,
    arguments: arguments,
    restorationId: restorationId,
    transitionDuration: _pageTransitionDuration,
    reverseTransitionDuration: _reversePageTransitionDuration,
    transitionsBuilder: (_, animation, _, child) {
      return AppPageTransition(animation: animation, child: child);
    },
    child: child,
  );
}

Route<T> appPageRoute<T>({
  required WidgetBuilder builder,
  RouteSettings? settings,
}) {
  return PageRouteBuilder<T>(
    settings: settings,
    transitionDuration: _pageTransitionDuration,
    reverseTransitionDuration: _reversePageTransitionDuration,
    pageBuilder: (context, _, _) => builder(context),
    transitionsBuilder: (_, animation, _, child) {
      return AppPageTransition(animation: animation, child: child);
    },
  );
}

class AppPageTransition extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const AppPageTransition({
    super.key,
    required this.animation,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
        child: child,
      ),
    );
  }
}
