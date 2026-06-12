import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  final _schoolName = TextEditingController(text: 'ProfExcellent');
  final _schoolAddress = TextEditingController();
  final _schoolPhone = TextEditingController();
  final _schoolEmail = TextEditingController();

  final _adminLastName = TextEditingController(text: 'Administrateur');
  final _adminFirstName = TextEditingController(text: 'Utilisateur');
  final _adminEmail = TextEditingController();
  final _adminPassword = TextEditingController();

  final _paymentMethodController = TextEditingController();
  final _bankName = TextEditingController();
  final _bankAccountHolder = TextEditingController();
  final _bankIban = TextEditingController();
  final _bankSwift = TextEditingController();

  final _memberName = TextEditingController();
  final _memberEmail = TextEditingController();
  String _memberRole = 'admin';

  List<String> _paymentMethods = <String>[
    'admin_ui.settings.default_payment_method_1'.tr(),
    'admin_ui.settings.default_payment_method_2'.tr(),
  ];

  final List<_PanelMember> _members = <_PanelMember>[
    _PanelMember(
      name: 'Administrateur Principal',
      email: 'admin@profexcellent.com',
      role: 'admin',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    _schoolName.dispose();
    _schoolAddress.dispose();
    _schoolPhone.dispose();
    _schoolEmail.dispose();
    _adminLastName.dispose();
    _adminFirstName.dispose();
    _adminEmail.dispose();
    _adminPassword.dispose();
    _paymentMethodController.dispose();
    _bankName.dispose();
    _bankAccountHolder.dispose();
    _bankIban.dispose();
    _bankSwift.dispose();
    _memberName.dispose();
    _memberEmail.dispose();
    super.dispose();
  }

  void _showSavedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('admin_ui.settings.saved'.tr())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.settings',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.shell.settings'),
          ],
          onRefresh: () async {},
        ),
        Material(
          color: c.cardBg,
          child: TabBar(
            controller: _tab,
            isScrollable: true,
            labelColor: AdminUiColors.primary,
            unselectedLabelColor: c.textSecondary,
            tabs: [
              Tab(text: 'admin_ui.settings.tabs.establishment'.tr()),
              Tab(text: 'admin_ui.settings.tabs.account'.tr()),
              Tab(text: 'admin_ui.settings.tabs.payments'.tr()),
              Tab(text: 'admin_ui.settings.tabs.users'.tr()),
              Tab(text: 'admin_ui.settings.tabs.security'.tr()),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _buildEstablishmentTab(),
              _buildAccountTab(),
              _buildPaymentsTab(),
              _buildUsersTab(),
              _buildSecurityTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEstablishmentTab() {
    return ListView(
      padding: AdminUiLayout.pagePadding,
      children: [
        _SectionCard(
          title: 'admin_ui.settings.establishment.title'.tr(),
          subtitle: 'admin_ui.settings.establishment.subtitle'.tr(),
          child: Column(
            children: [
              _field(
                controller: _schoolName,
                label: 'admin_ui.settings.establishment.school_name'.tr(),
              ),
              const SizedBox(height: 12),
              _field(
                controller: _schoolAddress,
                label: 'admin_ui.settings.establishment.address'.tr(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _field(
                      controller: _schoolPhone,
                      label: 'admin_ui.settings.establishment.phone'.tr(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      controller: _schoolEmail,
                      label: 'admin_ui.settings.establishment.email'.tr(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  onPressed: _showSavedMessage,
                  icon: const Icon(Icons.save_outlined),
                  label: Text('app.save'.tr()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccountTab() {
    return ListView(
      padding: AdminUiLayout.pagePadding,
      children: [
        _SectionCard(
          title: 'admin_ui.settings.account.title'.tr(),
          subtitle: 'admin_ui.settings.account.subtitle'.tr(),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _field(
                      controller: _adminLastName,
                      label: 'admin_ui.settings.account.last_name'.tr(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      controller: _adminFirstName,
                      label: 'admin_ui.settings.account.first_name'.tr(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _field(
                controller: _adminEmail,
                label: 'admin_ui.settings.account.email'.tr(),
              ),
              const SizedBox(height: 12),
              _field(
                controller: _adminPassword,
                label: 'admin_ui.settings.account.password'.tr(),
                obscureText: true,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'admin_ui.settings.account.path_hint'.tr(),
                  style: TextStyle(
                    fontSize: 12,
                    color: AdminUiColors.of(context).textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  onPressed: _showSavedMessage,
                  icon: const Icon(Icons.manage_accounts_outlined),
                  label: Text('admin_ui.settings.account.update'.tr()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentsTab() {
    final c = AdminUiColors.of(context);
    return ListView(
      padding: AdminUiLayout.pagePadding,
      children: [
        _SectionCard(
          title: 'admin_ui.settings.payments.title'.tr(),
          subtitle: 'admin_ui.settings.payments.subtitle'.tr(),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _field(
                      controller: _paymentMethodController,
                      label: 'admin_ui.settings.payments.add_method'.tr(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () {
                      final value = _paymentMethodController.text.trim();
                      if (value.isEmpty) return;
                      setState(() {
                        _paymentMethods = [..._paymentMethods, value];
                        _paymentMethodController.clear();
                      });
                    },
                    child: Text('app.add'.tr()),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _paymentMethods
                      .map(
                        (method) => Chip(
                          label: Text(method),
                          deleteIcon: const Icon(Icons.close, size: 18),
                          onDeleted: () {
                            setState(() {
                              _paymentMethods = _paymentMethods
                                  .where((e) => e != method)
                                  .toList();
                            });
                          },
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.tableRowHover,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.borderColor),
                ),
                child: Column(
                  children: [
                    _field(
                      controller: _bankName,
                      label: 'admin_ui.settings.payments.bank_name'.tr(),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      controller: _bankAccountHolder,
                      label: 'admin_ui.settings.payments.account_holder'.tr(),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      controller: _bankIban,
                      label: 'admin_ui.settings.payments.iban'.tr(),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      controller: _bankSwift,
                      label: 'admin_ui.settings.payments.swift'.tr(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  onPressed: _showSavedMessage,
                  icon: const Icon(Icons.account_balance_outlined),
                  label: Text('admin_ui.settings.payments.save'.tr()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUsersTab() {
    final c = AdminUiColors.of(context);
    return ListView(
      padding: AdminUiLayout.pagePadding,
      children: [
        _SectionCard(
          title: 'admin_ui.settings.users.title'.tr(),
          subtitle: 'admin_ui.settings.users.subtitle'.tr(),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _field(
                      controller: _memberName,
                      label: 'admin_ui.settings.users.name'.tr(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      controller: _memberEmail,
                      label: 'admin_ui.settings.users.email'.tr(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _memberRole,
                      items: [
                        DropdownMenuItem(
                          value: 'admin',
                          child:
                              Text('admin_ui.settings.users.role_admin'.tr()),
                        ),
                        DropdownMenuItem(
                          value: 'user',
                          child: Text('admin_ui.settings.users.role_user'.tr()),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _memberRole = value);
                      },
                      decoration:
                          _decoration('admin_ui.settings.users.role'.tr()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: () {
                      final name = _memberName.text.trim();
                      final email = _memberEmail.text.trim();
                      if (name.isEmpty || email.isEmpty) return;
                      setState(() {
                        _members.add(
                          _PanelMember(
                            name: name,
                            email: email,
                            role: _memberRole,
                          ),
                        );
                        _memberName.clear();
                        _memberEmail.clear();
                        _memberRole = 'user';
                      });
                    },
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text('app.add'.tr()),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: c.borderColor),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _members.length; i++) ...[
                      ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 15,
                          backgroundColor: c.tableRowHover,
                          child: Icon(Icons.person_outline,
                              size: 17, color: c.textPrimary),
                        ),
                        title: Text(_members[i].name),
                        subtitle: Text(
                          '${_members[i].email} • ${_members[i].roleLabel(context)}',
                        ),
                        trailing: IconButton(
                          tooltip: 'app.delete'.tr(),
                          icon: const Icon(Icons.delete_outline,
                              color: Color(0xFFB91C1C)),
                          onPressed: () {
                            setState(() => _members.removeAt(i));
                          },
                        ),
                      ),
                      if (i != _members.length - 1)
                        Divider(color: c.borderColor),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityTab() {
    return ListView(
      padding: AdminUiLayout.pagePadding,
      children: [
        _SectionCard(
          title: 'admin_ui.settings.security.title'.tr(),
          subtitle: 'admin_ui.settings.security.subtitle'.tr(),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB91C1C),
                foregroundColor: const Color(0xFFFFFFFF),
              ),
              onPressed: () async {
                await context.read<AuthProvider>().logout();
                if (mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout_rounded),
              label: Text('auth.logout'.tr()),
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _decoration(String label) {
    final c = AdminUiColors.of(context);
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: c.inputBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AdminUiColors.primary, width: 1.2),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      decoration: _decoration(label),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 13, color: c.textSecondary),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _PanelMember {
  const _PanelMember({
    required this.name,
    required this.email,
    required this.role,
  });

  final String name;
  final String email;
  final String role;

  String roleLabel(BuildContext context) {
    if (role == 'admin') return 'admin_ui.settings.users.role_admin'.tr();
    return 'admin_ui.settings.users.role_user'.tr();
  }
}
