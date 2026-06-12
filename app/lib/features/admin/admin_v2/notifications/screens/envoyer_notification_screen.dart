import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/notification_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/notification_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class EnvoyerNotificationScreen extends StatefulWidget {
  const EnvoyerNotificationScreen({super.key});

  @override
  State<EnvoyerNotificationScreen> createState() =>
      _EnvoyerNotificationScreenState();
}

class _EnvoyerNotificationScreenState extends State<EnvoyerNotificationScreen> {
  final _repo = NotificationV2Repository();
  final _titre = TextEditingController();
  final _corps = TextEditingController();
  String _type = 'annonce_generale';
  String _dest = 'all';
  bool _sending = false;

  static const _types = [
    'paiement_rappel',
    'rapport_disponible',
    'seance_programmee',
    'absence_signalee',
    'annonce_generale',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationV2Provider>().load();
    });
  }

  @override
  void dispose() {
    _titre.dispose();
    _corps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationV2Provider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.notifications',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.notifications.breadcrumb'),
          ],
          onRefresh: () => context.read<NotificationV2Provider>().load(),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 1000;
              final form = Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AdminUiColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _titre,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.notifications.field_title'.tr(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _corps,
                        maxLines: 5,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.notifications.field_body'.tr(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('admin_ui.notifications.types'.tr(),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _types.map((t) {
                          final sel = _type == t;
                          return FilterChip(
                            label: Text('admin_ui.notifications.type_$t'.tr()),
                            selected: sel,
                            onSelected: (_) => setState(() => _type = t),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Text('admin_v2.notifications.destinataires'.tr(),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      RadioGroup<String>(
                        groupValue: _dest,
                        onChanged: (v) => setState(() => _dest = v ?? 'all'),
                        child: Column(
                          children: [
                            RadioListTile<String>(
                              title: Text(
                                'admin_ui.notifications.dest_all'.tr(),
                              ),
                              value: 'all',
                            ),
                            RadioListTile<String>(
                              title: Text(
                                'admin_ui.notifications.dest_profs'.tr(),
                              ),
                              value: 'profs',
                            ),
                            RadioListTile<String>(
                              title: Text(
                                'admin_ui.notifications.dest_etudiants'.tr(),
                              ),
                              value: 'etudiants',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _sending
                            ? null
                            : () async {
                                setState(() => _sending = true);
                                try {
                                  await _repo.send({
                                    'destinataires': _dest,
                                    'titre': _titre.text.trim(),
                                    'corps': _corps.text.trim(),
                                    'type': _type,
                                  });
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'admin_ui.notifications.sent_ok'.tr(),
                                      ),
                                    ),
                                  );
                                  _titre.clear();
                                  _corps.clear();
                                  context.read<NotificationV2Provider>().load();
                                } finally {
                                  if (context.mounted) {
                                    setState(() => _sending = false);
                                  }
                                }
                              },
                        child: Text(
                          _sending
                              ? 'app.loading'.tr()
                              : 'admin_ui.notifications.send_now'.tr(),
                        ),
                      ),
                    ],
                  ),
                ),
              );

              final history = Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AdminUiColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'admin_ui.notifications.history_title'.tr(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: prov.items.isEmpty
                            ? Center(
                                child: Text(
                                  'admin_v2.notifications.empty_title'.tr(),
                                ),
                              )
                            : AdminDataTable(
                                columns: [
                                  AdminDataColumn(
                                    labelKey:
                                        'admin_ui.etudiant_detail.col_date',
                                    cellBuilder: (_, row, __) => Text(
                                      '${row['created_at'] ?? row['date'] ?? '-'}',
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey:
                                        'admin_ui.notifications.field_title',
                                    cellBuilder: (_, row, __) => Text(
                                      '${row['titre'] ?? ''}',
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey: 'admin_ui.notifications.col_type',
                                    cellBuilder: (_, row, __) => Text(
                                      '${row['type'] ?? '-'}',
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey: 'admin_ui.notifications.col_dest',
                                    cellBuilder: (_, row, __) => Text(
                                      '${row['destinataires'] ?? '-'}',
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey: 'admin_ui.notifications.col_sent',
                                    cellBuilder: (_, row, __) => Text(
                                      '${row['envoyes'] ?? row['count'] ?? '-'}',
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey: 'admin_ui.table.col_status',
                                    cellBuilder: (_, row, __) =>
                                        AdminStatusBadge(
                                      status: '${row['statut'] ?? 'effectue'}',
                                    ),
                                  ),
                                ],
                                rows: prov.items
                                    .map((e) => Map<String, dynamic>.from(e))
                                    .toList(),
                              ),
                      ),
                    ],
                  ),
                ),
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 1,
                      child: SingleChildScrollView(child: form),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: history,
                    ),
                  ],
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  form,
                  const SizedBox(height: 16),
                  SizedBox(height: 420, child: history),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
