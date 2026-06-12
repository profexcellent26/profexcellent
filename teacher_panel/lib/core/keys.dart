import 'package:flutter/material.dart';

/// Used so [SnackBar]s survive route changes (e.g. register → login).
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();
