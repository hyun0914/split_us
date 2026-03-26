import 'package:flutter/material.dart';

const double kTabletBreakpoint = 600;

class Responsive {
  static bool isWeb(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= kTabletBreakpoint;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < kTabletBreakpoint;
}
