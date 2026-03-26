import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_us/data/models/expense_model.dart';

class ExpenseRepository {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('expenses');

  Stream<List<ExpenseModel>> watchExpenses(String groupId) {
    return _collection
        .where('groupId', isEqualTo: groupId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(ExpenseModel.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> addExpense(ExpenseModel expense) async {
    await _collection.add(expense.toFirestore());
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    await _collection.doc(expense.id).update(expense.toFirestore());
  }

  Future<void> deleteExpense(String expenseId) async {
    await _collection.doc(expenseId).delete();
  }
}
