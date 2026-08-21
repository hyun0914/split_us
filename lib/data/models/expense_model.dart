import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseModel {
  final String id;
  final String groupId;
  final String title;
  final double amount;
  final String paidBy; // member id
  final List<String> splitWith; // member ids
  final Map<String, double>? splitAmounts; // null = equal split
  final DateTime createdAt;

  const ExpenseModel({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amount,
    required this.paidBy,
    required this.splitWith,
    required this.createdAt,
    this.splitAmounts,
  });

  factory ExpenseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ExpenseModel(
      id: doc.id,
      groupId: data['groupId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      paidBy: data['paidBy'] as String? ?? '',
      splitWith: List<String>.from(data['splitWith'] as List? ?? []),
      splitAmounts: data['splitAmounts'] != null
          ? Map<String, double>.from(
              (data['splitAmounts'] as Map).map(
                (k, v) => MapEntry(k as String, (v as num).toDouble()),
              ),
            )
          : null,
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
        if (splitAmounts != null) 'splitAmounts': splitAmounts,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  ExpenseModel copyWith({
    String? title,
    double? amount,
    String? paidBy,
    List<String>? splitWith,
    Map<String, double>? splitAmounts,
    bool clearSplitAmounts = false,
  }) {
    return ExpenseModel(
      id: id,
      groupId: groupId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      splitWith: splitWith ?? this.splitWith,
      splitAmounts:
          clearSplitAmounts ? null : (splitAmounts ?? this.splitAmounts),
      createdAt: createdAt,
    );
  }
}
