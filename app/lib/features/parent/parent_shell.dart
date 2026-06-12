import 'package:flutter/material.dart';
import 'package:profexcellent/features/parent/controllers/parent_controller.dart';
import 'package:profexcellent/features/parent/controllers/parent_messages_controller.dart';
import 'package:profexcellent/features/parent/widgets/parent_bottom_nav.dart';
import 'package:profexcellent/locator.dart';

/// Loads parent dashboard + messages once; bottom nav listens for unread badge only.
class ParentShell extends StatefulWidget {
  const ParentShell({super.key, required this.child});

  final Widget child;

  @override
  State<ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<ParentShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    await Future.wait([
      locator<ParentController>().loadDashboard(),
      locator<ParentMessagesController>().loadConversations(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final msg = locator<ParentMessagesController>();
    return Scaffold(
      backgroundColor: Colors.white,
      body: widget.child,
      bottomNavigationBar: AnimatedBuilder(
        animation: msg,
        builder: (context, _) => const ParentBottomNav(),
      ),
    );
  }
}
