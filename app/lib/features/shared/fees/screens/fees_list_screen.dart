import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_account_model.dart';
import 'package:profexcellent/features/shared/fees/providers/fees_provider.dart';
import 'package:profexcellent/features/shared/fees/widgets/fee_status_badge.dart';

/// School fee accounts list (web-first responsive table).
class FeesListScreen extends StatefulWidget {
  const FeesListScreen({
    super.key,
    this.allowRecordPayment = true,
    this.feesBasePath = '/school-admin/fees',
  });

  /// School admins can open student detail and record payments; parents read-only.
  final bool allowRecordPayment;

  /// Prefix before `/student/:id` (school admin vs parent shell).
  final String feesBasePath;

  @override
  State<FeesListScreen> createState() => _FeesListScreenState();
}

class _FeesListScreenState extends State<FeesListScreen> {
  final _searchCtrl = TextEditingController();
  String? _status;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FeesProvider>().loadFeeAccounts();
    });
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      context.read<FeesProvider>().loadFeeAccounts(
            status: _status,
            search: _searchCtrl.text,
            forceRefresh: true,
          );
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<FeesProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('fees_module.title'.tr()),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: ProfSearchBar(
              controller: _searchCtrl,
              hint: 'fees_module.search_hint'.tr(),
              onChanged: (_) {},
              onSearch: (q) {
                _searchDebounce?.cancel();
                context.read<FeesProvider>().loadFeeAccounts(
                      status: _status,
                      search: q,
                      forceRefresh: true,
                    );
              },
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                _chip(context, null, 'app.all'.tr()),
                _chip(context, 'pending', 'fees_module.status.pending'.tr()),
                _chip(context, 'partial', 'fees_module.status.partial'.tr()),
                _chip(context, 'paid', 'fees_module.status.paid'.tr()),
                _chip(context, 'overdue', 'fees_module.status.overdue'.tr()),
              ],
            ),
          ),
          if (prov.lastPage > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: _paginationBar(context, prov),
            ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: _body(prov),
          ),
        ],
      ),
    );
  }

  Widget _paginationBar(BuildContext context, FeesProvider prov) {
    return Row(
      children: [
        IconButton(
          tooltip: 'fees_module.page_prev'.tr(),
          onPressed: prov.currentPage > 1
              ? () => prov.goToPage(prov.currentPage - 1)
              : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          'fees_module.page_info'.tr(
            namedArgs: {
              'current': '${prov.currentPage}',
              'total': '${prov.lastPage}',
            },
          ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        IconButton(
          tooltip: 'fees_module.page_next'.tr(),
          onPressed: prov.currentPage < prov.lastPage
              ? () => prov.goToPage(prov.currentPage + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  Widget _chip(BuildContext context, String? value, String label) {
    final selected = _status == value;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          setState(() => _status = value);
          context.read<FeesProvider>().loadFeeAccounts(
                status: value,
                search: _searchCtrl.text,
                forceRefresh: true,
              );
        },
      ),
    );
  }

  Widget _body(FeesProvider prov) {
    if (prov.listLoading && prov.accounts.isEmpty) {
      return const ProfSkeletonLoader();
    }
    if (prov.listErrorKey != null) {
      return ProfEmptyState(
        icon: Icons.error_outline,
        title: 'fees_module.error_load'.tr(),
        subtitle: prov.listErrorKey?.tr() ?? 'app.error.generic'.tr(),
        actionLabel: 'app.retry'.tr(),
        onAction: () => prov.loadFeeAccounts(
              status: _status,
              search: _searchCtrl.text,
              forceRefresh: true,
            ),
      );
    }
    if (prov.state == FeesUiState.empty || prov.accounts.isEmpty) {
      return ProfEmptyState(
        icon: Icons.payments_outlined,
        title: 'fees_module.empty'.tr(),
        subtitle: 'app.empty.subtitle'.tr(),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        final narrow = c.maxWidth < 720;
        if (narrow) {
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: prov.accounts.length + (prov.hasMore ? 1 : 0),
            itemBuilder: (context, i) {
              if (i >= prov.accounts.length) {
                return TextButton(
                  onPressed: prov.loadingMore
                      ? null
                      : () => prov.loadFeeAccounts(
                            status: _status,
                            search: _searchCtrl.text,
                            append: true,
                          ),
                  child: prov.loadingMore
                      ? const CircularProgressIndicator()
                      : Text('fees_module.load_more'.tr()),
                );
              }
              return _cardTile(context, prov.accounts[i]);
            },
          );
        }
        return Scrollbar(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(minWidth: c.maxWidth - AppSpacing.md * 2),
              child: DataTable(
                headingRowHeight: 48,
                dataRowMinHeight: 52,
                columns: [
                  DataColumn(label: Text('fees_module.student'.tr())),
                  DataColumn(label: Text('fees_module.class_label'.tr())),
                  DataColumn(label: Text('fees_module.total_due'.tr())),
                  DataColumn(label: Text('fees_module.total_paid'.tr())),
                  DataColumn(label: Text('fees_module.balance'.tr())),
                  DataColumn(label: Text('fees_module.status_label'.tr())),
                  DataColumn(label: Text('fees_module.actions'.tr())),
                ],
                rows: [
                  for (final a in prov.accounts) _row(context, a),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  DataRow _row(BuildContext context, FeeAccountModel a) {
    return DataRow(
      cells: [
        DataCell(Text(a.studentName)),
        DataCell(Text(a.className ?? '—')),
        DataCell(Text(a.totalDue.toStringAsFixed(2))),
        DataCell(Text(a.totalPaid.toStringAsFixed(2))),
        DataCell(Text(a.balance.toStringAsFixed(2))),
        DataCell(
          FeeStatusBadge(
            serverStatus: a.status,
            dueDate: a.dueDate,
            balance: a.balance,
          ),
        ),
        DataCell(
          TextButton(
            onPressed: () => context.push(
              '${widget.feesBasePath}/student/${a.studentId}',
            ),
            child: Text('fees_module.view'.tr()),
          ),
        ),
      ],
    );
  }

  Widget _cardTile(BuildContext context, FeeAccountModel a) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        title: Text(a.studentName),
        subtitle: Text(
          '${'fees_module.balance'.tr()}: ${a.balance.toStringAsFixed(2)}',
        ),
        trailing: FeeStatusBadge(
          serverStatus: a.status,
          dueDate: a.dueDate,
          balance: a.balance,
        ),
        onTap: () =>
            context.push('${widget.feesBasePath}/student/${a.studentId}'),
      ),
    );
  }
}
