import 'package:cloud_firestore/cloud_firestore.dart';

class MemberModel {
  final String id;
  final String name;
  final DateTime joinedAt;

  const MemberModel({
    required this.id,
    required this.name,
    required this.joinedAt,
  });

  factory MemberModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return MemberModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      joinedAt:
          (data['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'joinedAt': Timestamp.fromDate(joinedAt),
      };

  MemberModel copyWith({String? name}) {
    return MemberModel(id: id, name: name ?? this.name, joinedAt: joinedAt);
  }
}
