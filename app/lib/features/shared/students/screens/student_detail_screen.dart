import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_badge.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/students/data/models/parent_info_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_document_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

class StudentDetailScreen extends StatefulWidget {
  const StudentDetailScreen({super.key, required this.studentId});

  final String studentId;

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  bool get _schoolAdmin =>
      GoRouterState.of(context).uri.path.startsWith('/school-admin');

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentProvider>().loadStudentById(widget.studentId);
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _downloadCard() async {
    try {
      final bytes = await context
          .read<StudentProvider>()
          .downloadIdCard(widget.studentId);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/student_${widget.studentId}.pdf');
      await file.writeAsBytes(bytes, flush: true);
      await OpenFile.open(file.path);
      if (mounted) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.success,
          message: 'app.done'.tr(),
        );
      }
    } catch (_) {
      if (mounted) {
        ProfSnackbar.show(
          context,
          variant: ProfSnackbarVariant.error,
          message: 'app.error.generic'.tr(),
        );
      }
    }
  }

  Future<void> _call(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StudentProvider>();
    final s = prov.detail;

    if (prov.state == StudentUiState.loading && s == null) {
      return const Scaffold(
        body: ProfSkeletonLoader(variant: ProfSkeletonVariant.profile),
      );
    }
    if (prov.state == StudentUiState.error || s == null) {
      final key = prov.errorKey ?? 'app.error.generic';
      return Scaffold(
        appBar: AppBar(title: Text('students.title'.tr())),
        body: _StudentDetailErrorBody(
          errorKey: key,
          onRetry: () => prov.loadStudentById(widget.studentId),
        ),
      );
    }

    final initials = s.fullName.isNotEmpty
        ? s.fullName
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : '?';

    return Scaffold(
      floatingActionButton: _schoolAdmin
          ? FloatingActionButton(
              onPressed: () {
                context.push('/school-admin/students/${widget.studentId}/edit');
              },
              child: const Icon(Icons.edit_outlined),
            )
          : null,
      body: NestedScrollView(
        headerSliverBuilder: (context, inner) => [
          if (prov.fromOfflineCache)
            SliverToBoxAdapter(
              child: Material(
                color: AppColors.warning.withValues(alpha: 0.15),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off_outlined,
                          color: AppColors.warning, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'app.offline_cache_banner'.tr(),
                          style: AppTextStyles.forLocale(
                            context,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 13,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          SliverAppBar(
            pinned: true,
            expandedHeight: 200,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.only(top: 48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Hero(
                      tag: 'student-avatar-${s.id}',
                      child: ProfAvatar(
                        imageUrl: s.photoUrl,
                        initials: initials,
                        size: ProfAvatarSize.large,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      s.fullName,
                      style: AppTextStyles.forLocale(
                        context,
                        color: Colors.white,
                        size: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                    ProfBadge.status(
                      label: s.status,
                      statusType: s.status == 'inactive'
                          ? ProfStatusBadgeType.inactive
                          : ProfStatusBadgeType.active,
                    ),
                  ],
                ),
              ),
            ),
            bottom: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: [
                Tab(text: 'students.detail.tabs.info'.tr()),
                Tab(text: 'students.detail.tabs.parent'.tr()),
                Tab(text: 'students.detail.tabs.documents'.tr()),
                Tab(text: 'students.detail.tabs.history'.tr()),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabs,
          children: [
            _InfoTab(student: s),
            _ParentTab(
              parent: prov.detailParent,
              onCall: _call,
            ),
            _DocumentsTab(
              documents: prov.detailDocuments,
              onOpen: (url) async {
                final uri = Uri.parse(url);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
            ),
            _HistoryTab(student: s),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ProfButton(
            label: 'students.detail.download_id_card'.tr(),
            fullWidth: true,
            onPressed: _downloadCard,
          ),
        ),
      ),
    );
  }
}

class _InfoTab extends StatelessWidget {
  const _InfoTab({required this.student});

  final StudentModel student;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row(context, 'students.form.first_name'.tr(), student.firstName),
              _row(context, 'students.form.last_name'.tr(), student.lastName),
              _row(context, 'students.form.gender'.tr(), student.gender),
              _row(
                context,
                'students.form.dob'.tr(),
                student.dateOfBirth?.toIso8601String().split('T').first ?? '—',
              ),
              _row(context, 'students.form.address'.tr(), student.address ?? '—'),
              _row(
                context,
                'students.form.medical_notes'.tr(),
                student.medicalNotes ?? '—',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              k,
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                size: 13,
                weight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              v,
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 14,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParentTab extends StatelessWidget {
  const _ParentTab({required this.parent, required this.onCall});

  final ParentInfoModel? parent;
  final void Function(String?) onCall;

  @override
  Widget build(BuildContext context) {
    final p = parent;
    if (p == null) {
      return Center(child: Text('app.empty.subtitle'.tr()));
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _p(context, 'students.form.father_name'.tr(), p.fatherName),
              _p(context, 'students.form.mother_name'.tr(), p.motherName),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('students.form.phone_primary'.tr()),
                subtitle: Text(p.phonePrimary ?? '—'),
                trailing: IconButton(
                  icon: const Icon(Icons.call, color: AppColors.primary),
                  onPressed: () => onCall(p.phonePrimary),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('students.form.phone_secondary'.tr()),
                subtitle: Text(p.phoneSecondary ?? '—'),
                trailing: IconButton(
                  icon: const Icon(Icons.call, color: AppColors.secondary),
                  onPressed: () => onCall(p.phoneSecondary),
                ),
              ),
              _p(context, 'students.form.parent_email'.tr(), p.email),
              _p(context, 'students.form.occupation'.tr(), p.occupation),
            ],
          ),
        ),
      ],
    );
  }

  Widget _p(BuildContext context, String k, String? v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            k,
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
              size: 13,
              weight: FontWeight.w500,
            ),
          ),
          Text(
            v ?? '—',
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 14,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentsTab extends StatelessWidget {
  const _DocumentsTab({required this.documents, required this.onOpen});

  final List<StudentDocumentModel> documents;
  final void Function(String url) onOpen;

  @override
  Widget build(BuildContext context) {
    if (documents.isEmpty) {
      return Center(child: Text('app.empty.subtitle'.tr()));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: documents.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) {
        final d = documents[i];
        return ProfCard(
          child: ListTile(
            title: Text(d.fileName),
            subtitle: Text(d.documentType),
            trailing: IconButton(
              icon: const Icon(Icons.download_outlined),
              onPressed: () => onOpen(d.fileUrl),
            ),
          ),
        );
      },
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.student});

  final StudentModel student;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                leading: const Icon(Icons.event_note, color: AppColors.primary),
                title: Text('students.form.class_label'.tr()),
                subtitle: Text(student.className ?? '—'),
              ),
              ListTile(
                leading: const Icon(Icons.how_to_reg, color: AppColors.success),
                title: Text('students.detail.enrollment'.tr()),
                subtitle: Text(
                  student.enrollmentDate?.toIso8601String().split('T').first ??
                      '—',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.update, color: AppColors.secondary),
                title: Text('students.detail.updated'.tr()),
                subtitle: Text(
                  student.updatedAt?.toIso8601String() ?? '—',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StudentDetailErrorBody extends StatelessWidget {
  const _StudentDetailErrorBody({
    required this.errorKey,
    required this.onRetry,
  });

  final String errorKey;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (errorKey == 'auth.session_expired') {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'auth.session_expired'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 16,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ProfButton(
                label: 'auth.login'.tr(),
                fullWidth: true,
                onPressed: () => context.go('/login'),
              ),
            ],
          ),
        ),
      );
    }
    if (errorKey == 'app.error.permission_denied') {
      return ProfEmptyState(
        icon: Icons.lock_outline,
        title: 'app.error.permission_denied'.tr(),
        subtitle: 'app.error.permission_denied_hint'.tr(),
        actionLabel: 'app.back'.tr(),
        onAction: () => context.pop(),
      );
    }
    final isServer = errorKey == 'app.error.server_support';
    final showRetry = errorKey == 'app.error.network' ||
        errorKey == 'app.error.generic' ||
        errorKey == 'app.error.server' ||
        isServer;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isServer ? Icons.cloud_off_outlined : Icons.error_outline,
              size: 48,
              color: AppColors.error.withValues(alpha: 0.8),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              errorKey.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            if (isServer) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'app.error.server_support_detail'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                  size: 14,
                  weight: FontWeight.w400,
                ),
              ),
            ],
            if (showRetry) ...[
              const SizedBox(height: AppSpacing.lg),
              ProfButton(
                label: 'app.retry'.tr(),
                fullWidth: true,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
