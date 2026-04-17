import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_us/data/models/expense_model.dart';

class ExpenseRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _ref(String groupId) =>
      _db.collection('groups').doc(groupId).collection('expenses');

  Stream<List<ExpenseModel>> watchExpenses(String groupId) {
    return _ref(groupId).snapshots().map((snap) {
      final list = snap.docs.map(ExpenseModel.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> addExpense(ExpenseModel expense) async {
    await _ref(expense.groupId).add(expense.toFirestore());
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    await _ref(expense.groupId).doc(expense.id).update(expense.toFirestore());
  }

  Future<void> deleteExpense(String groupId, String expenseId) async {
    await _ref(groupId).doc(expenseId).delete();
  }
}
