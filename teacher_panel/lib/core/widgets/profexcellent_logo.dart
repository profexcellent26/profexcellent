import 'package:flutter/material.dart';

/// ProfExcellent brand mark from [assets/images/logo_pe.jpg].
class ProfExcellentLogo extends StatelessWidget {
  const ProfExcellentLogo({super.key, this.size = 80});

  final double size;

  static const _asset = 'assets/images/logo_pe.jpg';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}
