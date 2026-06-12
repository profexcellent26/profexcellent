import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

enum _SupportStatus { open, inProgress, pending, resolved, closed }

enum _SupportPriority { high, medium, low }

class _SupportTicket {
  const _SupportTicket({
    required this.subject,
    required this.description,
    required this.status,
    required this.priority,
    required this.category,
    required this.createdAt,
  });

  final String subject;
  final String description;
  final _SupportStatus status;
  final _SupportPriority priority;
  final String category;
  final DateTime createdAt;
}

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const List<String> _categories = [
    'billing',
    'technical',
    'account',
    'data',
    'feature',
    'training',
    'integration',
    'general',
  ];

  final _query = TextEditingController();
  final List<_SupportTicket> _tickets = [];

  _SupportStatus? _statusFilter;
  _SupportPriority? _priorityFilter;
  String? _categoryFilter;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<_SupportTicket> get _filteredTickets {
    final q = _query.text.trim().toLowerCase();
    return _tickets.where((ticket) {
      if (_statusFilter != null && ticket.status != _statusFilter) {
        return false;
      }
      if (_priorityFilter != null && ticket.priority != _priorityFilter) {
        return false;
      }
      if (_categoryFilter != null && ticket.category != _categoryFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return ticket.subject.toLowerCase().contains(q) ||
          ticket.description.toLowerCase().contains(q);
    }).toList();
  }

  int _countBy(_SupportStatus status) =>
      _tickets.where((t) => t.status == status).length;

  String _statusLabel(_SupportStatus status) {
    switch (status) {
      case _SupportStatus.open:
        return 'admin_ui.support.status_open'.tr();
      case _SupportStatus.inProgress:
        return 'admin_ui.support.status_in_progress'.tr();
      case _SupportStatus.pending:
        return 'admin_ui.support.status_pending'.tr();
      case _SupportStatus.resolved:
        return 'admin_ui.support.status_resolved'.tr();
      case _SupportStatus.closed:
        return 'admin_ui.support.status_closed'.tr();
    }
  }

  String _priorityLabel(_SupportPriority priority) {
    switch (priority) {
      case _SupportPriority.high:
        return 'admin_ui.support.priority_high'.tr();
      case _SupportPriority.medium:
        return 'admin_ui.support.priority_medium'.tr();
      case _SupportPriority.low:
        return 'admin_ui.support.priority_low'.tr();
    }
  }

  String _categoryLabel(String category) {
    return 'admin_ui.support.category_$category'.tr();
  }

  Future<void> _openCreateDialog() async {
    final created = await showDialog<_SupportTicket>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _CreateTicketDialog(),
    );
    if (created == null) return;
    setState(() => _tickets.insert(0, created));
  }

  void _resetFilters() {
    setState(() {
      _query.clear();
      _statusFilter = null;
      _priorityFilter = null;
      _categoryFilter = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredTickets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.support',
          actions: [
            FilledButton.icon(
              onPressed: _openCreateDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text('admin_ui.support.new_ticket'.tr()),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              _SupportKpis(
                openCount: _countBy(_SupportStatus.open),
                inProgressCount: _countBy(_SupportStatus.inProgress),
                pendingCount: _countBy(_SupportStatus.pending),
                resolvedCount: _countBy(_SupportStatus.resolved),
              ),
              const SizedBox(height: 14),
              _SupportFilters(
                queryController: _query,
                statusFilter: _statusFilter,
                priorityFilter: _priorityFilter,
                categoryFilter: _categoryFilter,
                categories: _categories,
                statusLabel: _statusLabel,
                priorityLabel: _priorityLabel,
                categoryLabel: _categoryLabel,
                onStatusChanged: (value) =>
                    setState(() => _statusFilter = value),
                onPriorityChanged: (value) =>
                    setState(() => _priorityFilter = value),
                onCategoryChanged: (value) =>
                    setState(() => _categoryFilter = value),
                onSearch: () => setState(() {}),
                onReset: _resetFilters,
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                Container(
                  decoration: BoxDecoration(
                    color: AdminUiColors.bgCard,
                    borderRadius: BorderRadius.circular(AdminUiRadius.lg),
                    border: Border.all(color: AdminUiColors.border),
                    boxShadow: AdminUiShadows.card,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: AdminEmptyState(
                    icon: Icons.support_agent_outlined,
                    title: 'admin_ui.support.empty_title'.tr(),
                    subtitle: 'admin_ui.support.empty_subtitle'.tr(),
                    actionLabel: 'admin_ui.support.new_ticket'.tr(),
                    onAction: _openCreateDialog,
                    maxContentWidth: 520,
                  ),
                )
              else
                _TicketsTable(
                  tickets: filtered,
                  statusLabel: _statusLabel,
                  priorityLabel: _priorityLabel,
                  categoryLabel: _categoryLabel,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SupportKpis extends StatelessWidget {
  const _SupportKpis({
    required this.openCount,
    required this.inProgressCount,
    required this.pendingCount,
    required this.resolvedCount,
  });

  final int openCount;
  final int inProgressCount;
  final int pendingCount;
  final int resolvedCount;

  @override
  Widget build(BuildContext context) {
    Widget card({
      required IconData icon,
      required Color color,
      required int count,
      required String title,
    }) {
      return Expanded(
        child: Container(
          decoration: BoxDecoration(
            color: AdminUiColors.bgCard,
            borderRadius: BorderRadius.circular(AdminUiRadius.lg),
            border: Border.all(color: AdminUiColors.border),
            boxShadow: AdminUiShadows.card,
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AdminUiColors.textPrimary,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AdminUiColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        card(
          icon: Icons.radio_button_checked_rounded,
          color: const Color(0xFFF43F5E),
          count: openCount,
          title: 'admin_ui.support.status_open'.tr(),
        ),
        const SizedBox(width: 10),
        card(
          icon: Icons.watch_later_outlined,
          color: const Color(0xFF4F7CFF),
          count: inProgressCount,
          title: 'admin_ui.support.status_in_progress'.tr(),
        ),
        const SizedBox(width: 10),
        card(
          icon: Icons.mark_chat_unread_outlined,
          color: const Color(0xFFEAB308),
          count: pendingCount,
          title: 'admin_ui.support.status_pending'.tr(),
        ),
        const SizedBox(width: 10),
        card(
          icon: Icons.check_rounded,
          color: const Color(0xFF22C55E),
          count: resolvedCount,
          title: 'admin_ui.support.status_resolved'.tr(),
        ),
      ],
    );
  }
}

class _SupportFilters extends StatelessWidget {
  const _SupportFilters({
    required this.queryController,
    required this.statusFilter,
    required this.priorityFilter,
    required this.categoryFilter,
    required this.categories,
    required this.statusLabel,
    required this.priorityLabel,
    required this.categoryLabel,
    required this.onStatusChanged,
    required this.onPriorityChanged,
    required this.onCategoryChanged,
    required this.onSearch,
    required this.onReset,
  });

  final TextEditingController queryController;
  final _SupportStatus? statusFilter;
  final _SupportPriority? priorityFilter;
  final String? categoryFilter;
  final List<String> categories;
  final String Function(_SupportStatus status) statusLabel;
  final String Function(_SupportPriority priority) priorityLabel;
  final String Function(String category) categoryLabel;
  final ValueChanged<_SupportStatus?> onStatusChanged;
  final ValueChanged<_SupportPriority?> onPriorityChanged;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback onSearch;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              controller: queryController,
              decoration: InputDecoration(
                labelText: 'admin_ui.support.search'.tr(),
                hintText: 'admin_ui.support.search_hint'.tr(),
              ),
              onSubmitted: (_) => onSearch(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<_SupportStatus?>(
              initialValue: statusFilter,
              decoration:
                  InputDecoration(labelText: 'admin_ui.support.status'.tr()),
              items: [
                DropdownMenuItem<_SupportStatus?>(
                  value: null,
                  child: Text('admin_ui.support.all_statuses'.tr()),
                ),
                for (final status in _SupportStatus.values)
                  DropdownMenuItem<_SupportStatus?>(
                    value: status,
                    child: Text(statusLabel(status)),
                  ),
              ],
              onChanged: onStatusChanged,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<_SupportPriority?>(
              initialValue: priorityFilter,
              decoration:
                  InputDecoration(labelText: 'admin_ui.support.priority'.tr()),
              items: [
                DropdownMenuItem<_SupportPriority?>(
                  value: null,
                  child: Text('admin_ui.support.all_priorities'.tr()),
                ),
                for (final priority in _SupportPriority.values)
                  DropdownMenuItem<_SupportPriority?>(
                    value: priority,
                    child: Text(priorityLabel(priority)),
                  ),
              ],
              onChanged: onPriorityChanged,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String?>(
              initialValue: categoryFilter,
              decoration:
                  InputDecoration(labelText: 'admin_ui.support.category'.tr()),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text('admin_ui.support.all_categories'.tr()),
                ),
                for (final category in categories)
                  DropdownMenuItem<String?>(
                    value: category,
                    child: Text(categoryLabel(category)),
                  ),
              ],
              onChanged: onCategoryChanged,
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: onSearch,
            child: const Icon(Icons.search_rounded, size: 18),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onReset,
            child: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _TicketsTable extends StatelessWidget {
  const _TicketsTable({
    required this.tickets,
    required this.statusLabel,
    required this.priorityLabel,
    required this.categoryLabel,
  });

  final List<_SupportTicket> tickets;
  final String Function(_SupportStatus status) statusLabel;
  final String Function(_SupportPriority priority) priorityLabel;
  final String Function(String category) categoryLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AdminUiColors.tableHeader),
          headingTextStyle: const TextStyle(
            color: AdminUiColors.tableHeaderText,
            fontWeight: FontWeight.w700,
          ),
          columns: [
            DataColumn(label: Text('admin_ui.support.table_subject'.tr())),
            DataColumn(label: Text('admin_ui.support.status'.tr())),
            DataColumn(label: Text('admin_ui.support.priority'.tr())),
            DataColumn(label: Text('admin_ui.support.category'.tr())),
            DataColumn(label: Text('admin_ui.support.table_created'.tr())),
          ],
          rows: [
            for (final ticket in tickets)
              DataRow(
                cells: [
                  DataCell(
                    Text(
                      ticket.subject,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AdminUiColors.textPrimary,
                      ),
                    ),
                  ),
                  DataCell(Text(statusLabel(ticket.status))),
                  DataCell(Text(priorityLabel(ticket.priority))),
                  DataCell(Text(categoryLabel(ticket.category))),
                  DataCell(
                    Text(
                      DateFormat('yyyy-MM-dd HH:mm').format(ticket.createdAt),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _CreateTicketDialog extends StatefulWidget {
  const _CreateTicketDialog();

  @override
  State<_CreateTicketDialog> createState() => _CreateTicketDialogState();
}

class _CreateTicketDialogState extends State<_CreateTicketDialog> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _description = TextEditingController();

  _SupportPriority _priority = _SupportPriority.low;
  String _category = 'general';

  static const List<String> _categories = [
    'billing',
    'technical',
    'account',
    'data',
    'feature',
    'training',
    'integration',
    'general',
  ];

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  String _priorityLabel(_SupportPriority priority) {
    switch (priority) {
      case _SupportPriority.high:
        return 'admin_ui.support.priority_high'.tr();
      case _SupportPriority.medium:
        return 'admin_ui.support.priority_medium'.tr();
      case _SupportPriority.low:
        return 'admin_ui.support.priority_low'.tr();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('admin_ui.support.new_ticket'.tr()),
      content: SizedBox(
        width: 920,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _subject,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.support.subject'.tr(),
                          hintText: 'admin_ui.support.subject_hint'.tr(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'admin_ui.support.required'.tr();
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<_SupportPriority>(
                        initialValue: _priority,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.support.priority'.tr(),
                        ),
                        items: [
                          for (final priority in _SupportPriority.values)
                            DropdownMenuItem(
                              value: priority,
                              child: Text(_priorityLabel(priority)),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _priority = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'admin_ui.support.category'.tr(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AdminUiColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final category in _categories)
                      ChoiceChip(
                        label: Text('admin_ui.support.category_$category'.tr()),
                        selected: _category == category,
                        onSelected: (_) => setState(() => _category = category),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _description,
                  minLines: 5,
                  maxLines: 8,
                  decoration: InputDecoration(
                    labelText: 'admin_ui.support.description'.tr(),
                    hintText: 'admin_ui.support.description_hint'.tr(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'admin_ui.support.required'.tr();
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text('admin_ui.support.attachments'.tr()),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('admin_ui.form.cancel'.tr()),
        ),
        FilledButton.icon(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.of(context).pop(
              _SupportTicket(
                subject: _subject.text.trim(),
                description: _description.text.trim(),
                status: _SupportStatus.open,
                priority: _priority,
                category: _category,
                createdAt: DateTime.now(),
              ),
            );
          },
          icon: const Icon(Icons.send_rounded, size: 18),
          label: Text('admin_ui.support.submit'.tr()),
        ),
      ],
    );
  }
}
