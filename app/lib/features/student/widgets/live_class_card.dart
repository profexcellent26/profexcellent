import 'package:flutter/material.dart';

import '../models/live_session_model.dart';

/// Live session row — UI completes in Phase 2 Message 4.
class LiveClassCard extends StatelessWidget {
  const LiveClassCard({super.key, required this.session, this.onJoin});

  final LiveSessionModel session;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(session.title ?? ''),
      trailing: session.isLive == true ? TextButton(onPressed: onJoin, child: const Text('Join')) : null,
    );
  }
}
