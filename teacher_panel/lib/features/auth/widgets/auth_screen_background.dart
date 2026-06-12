import 'package:flutter/material.dart';

/// Full-screen purple gradient + soft circles for login / register.
class AuthScreenBackground extends StatelessWidget {
  const AuthScreenBackground({super.key, required this.child});

  final Widget child;

  static const Color purpleTop = Color(0xFF534AB7);
  static const Color purpleBottom = Color(0xFF2D2680);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [purpleTop, purpleBottom],
            ),
          ),
        ),
        Positioned(
          top: -40,
          right: -60,
          child: IgnorePointer(
            child: Container(
              width: 300,
              height: 300,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x33FFFFFF),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -30,
          left: -50,
          child: IgnorePointer(
            child: Container(
              width: 200,
              height: 200,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x22FFFFFF),
              ),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.sizeOf(context).height * 0.42,
          right: -20,
          child: IgnorePointer(
            child: Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x11FFFFFF),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
