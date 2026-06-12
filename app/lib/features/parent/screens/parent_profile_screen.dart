import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/locator.dart';

const Color _kPurple = Color(0xFF534AB7);

class ParentProfileScreen extends StatelessWidget {
  const ParentProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = locator<AuthProvider>();
    final u = auth.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: _kPurple.withValues(alpha: 0.15),
            child: Text(
              (u?.name.isNotEmpty == true ? u!.name[0] : 'P').toUpperCase(),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: _kPurple,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            u?.name ?? 'Parent',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          if (u?.email != null)
            Text(
              u!.email,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () async {
              await auth.logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
