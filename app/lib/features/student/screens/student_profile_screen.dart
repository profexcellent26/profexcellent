import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/student/controllers/student_dashboard_controller.dart';
import 'package:profexcellent/features/student/models/dashboard_summary_model.dart';

const Color _kPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

/// Profile hub with quick links for centre élève.
class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<StudentDashboardController>().loadSummary();
    });
  }

  String _initials(String name) {
    final p = name.trim().split(RegExp(r'\s+'));
    if (p.isEmpty) return '?';
    if (p.length == 1) {
      return p[0].isNotEmpty ? p[0][0].toUpperCase() : '?';
    }
    final a = p[0].isNotEmpty ? p[0][0] : '';
    final b = p[p.length - 1].isNotEmpty ? p[p.length - 1][0] : '';
    return ('$a$b').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dash = context.watch<StudentDashboardController>();
    final user = auth.user;
    final summary = dash.summary;

    final name = summary?.student.name.trim().isNotEmpty == true
        ? summary!.student.name.trim()
        : (user?.name ?? '');
    final email = user?.email ?? '';
    final initials = summary?.student.avatarInitials.isNotEmpty == true
        ? summary!.student.avatarInitials
        : _initials(name);

    final groups = summary?.groups ?? <DashboardGroupCard>[];

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: _kPurple,
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            name.isEmpty ? 'Student' : name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            email,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 28),
          Text(
            'Groups',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (groups.isEmpty)
            Text(
              dash.isLoading ? 'Loading…' : 'No group assigned',
              style: TextStyle(color: Colors.grey.shade600),
            )
          else
            ...groups.map(
              (g) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(Icons.groups_2_outlined, color: Colors.grey.shade700),
                  title: Text(g.name),
                  subtitle: Text(
                    '${g.subject} · ${g.teacherName}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          Text(
            'Quick links',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.bar_chart_outlined, color: _kPurple),
                  title: const Text('Grades'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/student/grades'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.event_available_outlined, color: _kPurple),
                  title: const Text('Attendance'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/student/attendance'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await context.read<AuthProvider>().logout();
                if (context.mounted) {
                  context.go('/login');
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade800,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
