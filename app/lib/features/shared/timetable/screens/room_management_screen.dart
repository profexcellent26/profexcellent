import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/timetable/data/models/room_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';

class RoomManagementScreen extends StatefulWidget {
  const RoomManagementScreen({super.key});

  @override
  State<RoomManagementScreen> createState() => _RoomManagementScreenState();
}

class _RoomManagementScreenState extends State<RoomManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<TimetableProvider>().loadRooms());
  }

  Future<void> _edit([RoomModel? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final cap = TextEditingController(
      text: existing?.capacity?.toString() ?? '',
    );
    final floor = TextEditingController(text: existing?.floor ?? '');
    final building = TextEditingController(text: existing?.building ?? '');
    var type = existing?.type ?? 'classroom';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(existing == null ? 'rooms.add'.tr() : 'app.edit'.tr()),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProfTextField(controller: name, label: 'rooms.title'.tr()),
                ProfTextField(
                  controller: cap,
                  label: 'rooms.capacity'.tr(),
                  keyboardType: TextInputType.number,
                ),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: InputDecoration(labelText: 'rooms.type_label'.tr()),
                  items: [
                    DropdownMenuItem(
                      value: 'classroom',
                      child: Text('rooms.type.classroom'.tr()),
                    ),
                    DropdownMenuItem(
                      value: 'lab',
                      child: Text('rooms.type.lab'.tr()),
                    ),
                    DropdownMenuItem(
                      value: 'gym',
                      child: Text('rooms.type.gym'.tr()),
                    ),
                    DropdownMenuItem(
                      value: 'library',
                      child: Text('rooms.type.library'.tr()),
                    ),
                  ],
                  onChanged: (v) => setSt(() => type = v ?? 'classroom'),
                ),
                ProfTextField(controller: floor, label: 'rooms.floor'.tr()),
                ProfTextField(controller: building, label: 'rooms.building'.tr()),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('app.cancel'.tr()),
            ),
            ProfButton(
              label: 'app.save'.tr(),
              onPressed: () async {
                final model = RoomModel(
                  id: existing?.id ?? '',
                  schoolId: existing?.schoolId ?? '',
                  name: name.text.trim(),
                  capacity: int.tryParse(cap.text.trim()),
                  type: type,
                  floor: floor.text.trim().isEmpty ? null : floor.text.trim(),
                  building: building.text.trim().isEmpty
                      ? null
                      : building.text.trim(),
                );
                final p = context.read<TimetableProvider>();
                if (existing == null) {
                  await p.createRoom(model);
                } else {
                  await p.updateRoom(existing.id, model);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<TimetableProvider>();
    return Scaffold(
      appBar: AppBar(title: Text('rooms.title'.tr())),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(null),
        child: const Icon(Icons.add),
      ),
      body: p.state == TimetableUiState.loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : p.rooms.isEmpty
              ? ProfEmptyState(
                  icon: Icons.meeting_room_outlined,
                  title: 'rooms.empty'.tr(),
                  subtitle: 'app.empty.subtitle'.tr(),
                  actionLabel: 'rooms.add'.tr(),
                  onAction: () => _edit(null),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: p.rooms.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final r = p.rooms[i];
                    return ProfCard(
                      onTap: () => _edit(r),
                      child: ListTile(
                        title: Text(r.name),
                        subtitle: Text(
                          '${'rooms.type_label'.tr()}: ${r.type} · ${'rooms.capacity'.tr()}: ${r.capacity ?? '—'}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final ok = await ProfDialog.show<bool>(
                              context,
                              variant: ProfDialogVariant.confirm,
                              title: 'app.delete'.tr(),
                              message: 'app.confirm'.tr(),
                              confirmLabel: 'app.delete'.tr(),
                              cancelLabel: 'app.cancel'.tr(),
                            );
                            if (ok == true) await p.deleteRoom(r.id);
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
