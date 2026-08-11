import 'package:flutter/material.dart';

class ResponsivePhoneFrame extends StatelessWidget {
  final Widget child;

  const ResponsivePhoneFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // Pure mobile screen layout across all devices
    return child;
  }
}
