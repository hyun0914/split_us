import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseModel {
  final String id;
  final String groupId;
  final String title;
  final double amount;
  final String paidBy; // member id
  final List<String> splitWith; // member ids
  final DateTime createdAt;

  const ExpenseModel({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amount,
    required this.paidBy,
    required this.splitWith,
    required this.createdAt,
  });

  factory ExpenseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ExpenseModel(
      id: doc.id,
      groupId: data['groupId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      paidBy: data['paidBy'] as String? ?? '',
      splitWith: List<String>.from(data['splitWith'] as List? ?? []),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'groupId': groupId,
        'title': title,
        'amount': amount,
        'paidBy': paidBy,
        'splitWith': splitWith,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  ExpenseModel copyWith({
    String? title,
    double? amount,
    String? paidBy,
    List<String>? splitWith,
  }) {
    return ExpenseModel(
      id: id,
      groupId: groupId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      splitWith: splitWith ?? this.splitWith,
      createdAt: createdAt,
    );
  }
}
