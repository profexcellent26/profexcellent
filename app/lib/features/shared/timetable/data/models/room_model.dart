import 'package:flutter/foundation.dart';

@immutable
class RoomModel {
  const RoomModel({
    required this.id,
    required this.schoolId,
    required this.name,
    this.capacity,
    required this.type,
    this.floor,
    this.building,
  });

  final String id;
  final String schoolId;
  final String name;
  final int? capacity;
  final String type;
  final String? floor;
  final String? building;

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      capacity: json['capacity'] is int
          ? json['capacity'] as int
          : int.tryParse('${json['capacity'] ?? ''}'),
      type: '${json['type'] ?? 'classroom'}',
      floor: json['floor']?.toString(),
      building: json['building']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (capacity != null) 'capacity': capacity,
        'type': type,
        if (floor != null) 'floor': floor,
        if (building != null) 'building': building,
      };
}
