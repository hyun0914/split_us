import 'package:cloud_firestore/cloud_firestore.dart';

class SettlementRecordModel {
  final String id;
  final String fromId;
  final String toId;
  final double amount;
  final DateTime completedAt;

  const SettlementRecordModel({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.amount,
    required this.completedAt,
  });

  factory SettlementRecordModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return SettlementRecordModel(
      id: doc.id,
      fromId: data['fromId'] as String? ?? '',
      toId: data['toId'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      completedAt:
          (data['completedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'fromId': fromId,
        'toId': toId,
        'amount': amount,
        'completedAt': Timestamp.fromDate(completedAt),
      };
}
