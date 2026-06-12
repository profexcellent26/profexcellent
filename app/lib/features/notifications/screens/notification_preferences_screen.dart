import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  // eventType → {fcm, sms, email}
  final Map<String, Map<String, bool>> _prefs = {};
  bool _loaded = false;

  static const _events = [
    'attendance_absent',
    'exam_result',
    'fee_due',
    'new_message',
    'announcement',
    'leave_approved',
    'admission_update',
    'report_card',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().user;
      if (auth == null) return;
      final prov = context.read<NotificationProvider>();
      await prov.loadPreferences(auth.id);
      _buildPrefsFromProvider(prov);
    });
  }

  void _buildPrefsFromProvider(NotificationProvider prov) {
    // Init with defaults
    for (final e in _events) {
      _prefs[e] = {'fcm': true, 'sms': false, 'email': true};
    }
    // Override from server
    for (final raw in prov.preferences) {
      final type = '${raw['event_type'] ?? ''}';
      if (_events.contains(type)) {
        _prefs[type] = {
          'fcm': raw['fcm_enabled'] == true,
          'sms': raw['sms_enabled'] == true,
          'email': raw['email_enabled'] == true,
        };
      }
    }
    setState(() => _loaded = true);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationProvider>();
    final loading =
        prov.state == NotificationUiState.loading && !_loaded;

    return Scaffold(
      appBar: AppBar(
          title: Text('notification_prefs.title'.tr())),
      body: loading
          ? const ProfSkeletonLoader(
              variant: ProfSkeletonVariant.listItem)
          : Column(
              children: [
                // Header row
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm),
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest,
                  child: Row(
                    children: [
                      const Expanded(
                          flex: 3, child: SizedBox()),
                      ...[
                        'notification_prefs.channel.fcm',
                        'notification_prefs.channel.sms',
                        'notification_prefs.channel.email',
                      ].map((k) => SizedBox(
                            width: 56,
                            child: Text(
                              k.tr(),
                              style: AppTextStyles.forLocale(
                                context,
                                size: 10,
                                weight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          )),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: _events.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1),
                    itemBuilder: (ctx, i) =>
                        _PrefRow(
                      eventType: _events[i],
                      channels: _prefs[_events[i]] ??
                          {'fcm': true, 'sms': false, 'email': true},
                      onChanged: (ch, val) => setState(() {
                        _prefs[_events[i]]![ch] = val;
                      }),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: loading
                          ? null
                          : () => _save(prov),
                      child: Text(
                          'notification_prefs.save'.tr()),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _save(NotificationProvider prov) async {
    final body = <String, Map<String, bool>>{};
    for (final e in _events) {
      body[e] = _prefs[e] ?? {};
    }
    await prov.savePreferences({'preferences': body});
    if (!mounted) return;
    ProfSnackbar.show(
      context,
      variant: ProfSnackbarVariant.success,
      message: 'app.saved'.tr(),
    );
  }
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({
    required this.eventType,
    required this.channels,
    required this.onChanged,
  });
  final String eventType;
  final Map<String, bool> channels;
  final void Function(String channel, bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    final labelKey =
        'notification_prefs.events.$eventType';
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              labelKey.tr(),
              style: AppTextStyles.forLocale(
                context,
                size: 13,
                weight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          ...['fcm', 'sms', 'email'].map((ch) => SizedBox(
                width: 56,
                child: Transform.scale(
                  scale: 0.78,
                  child: Switch(
                    value: channels[ch] ?? false,
                    onChanged: (v) => onChanged(ch, v),
                    activeColor: AppColors.primary,
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
