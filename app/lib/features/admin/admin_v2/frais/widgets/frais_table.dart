import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/frais/models/frais_model.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';

class FraisTable extends StatelessWidget {
  const FraisTable({
    super.key,
    required this.rows,
    required this.money,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FraisModel> rows;
  final String Function(double amount) money;
  final ValueChanged<FraisModel> onEdit;
  final ValueChanged<FraisModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return AdminDataTable(
      columns: [
        AdminDataColumn(
          labelKey: 'admin_ui.frais.col_name',
          width: 240,
          cellBuilder: (_, row, __) => Text('${row['nom'] ?? ''}'),
        ),
        AdminDataColumn(
          labelKey: 'admin_ui.frais.col_type',
          width: 180,
          cellBuilder: (_, row, __) {
            final frais = FraisModel.fromMap(row);
            return Text(frais.typeLabel);
          },
        ),
        AdminDataColumn(
          labelKey: 'admin_ui.frais.col_amount',
          width: 140,
          cellBuilder: (_, row, __) {
            final frais = FraisModel.fromMap(row);
            return Text(
              money(frais.amount),
              style: const TextStyle(fontWeight: FontWeight.w600),
            );
          },
        ),
        AdminDataColumn(
          labelKey: 'admin_ui.frais.col_action',
          width: 100,
          cellBuilder: (_, row, __) {
            final frais = FraisModel.fromMap(row);
            return AdminTableIconActions(
              onEdit: frais.id > 0 ? () => onEdit(frais) : null,
              onDelete: frais.id > 0 ? () => onDelete(frais) : null,
            );
          },
        ),
      ],
      rows: rows.map((e) => e.raw).toList(),
      onPageChanged: null,
    );
  }
}
