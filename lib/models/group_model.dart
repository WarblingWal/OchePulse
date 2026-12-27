class GroupModel {
  final String id;
  final String name;
  final String joinCode;
  final String adminDeviceId;
  final List<String> memberDeviceIds;
  final DateTime createdAt;

  const GroupModel({
    required this.id,
    required this.name,
    required this.joinCode,
    required this.adminDeviceId,
    this.memberDeviceIds = const [],
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'joinCode': joinCode,
      'adminDeviceId': adminDeviceId,
      'memberDeviceIds': memberDeviceIds,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory GroupModel.fromMap(Map<String, dynamic> map, String docId) {
    return GroupModel(
      id: docId,
      name: map['name'] ?? 'Darts Group',
      joinCode: map['joinCode'] ?? '',
      adminDeviceId: map['adminDeviceId'] ?? '',
      memberDeviceIds: List<String>.from(map['memberDeviceIds'] ?? []),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
    );
  }
}
