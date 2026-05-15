import 'dart:math';
import 'package:split_us/data/models/expense_model.dart';
import 'package:split_us/data/models/member_model.dart';
import 'package:split_us/data/models/settlement_model.dart';

class SettlementCalculator {
  static SettlementSummary calculate(
    List<MemberModel> members,
    List<ExpenseModel> expenses,
  ) {
    if (members.isEmpty) return SettlementSummary.empty();

    final double total = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final double perPerson = total / members.length;

    final Map<String, double> balances = {
      for (final m in members) m.id: 0.0,
    };

    for (final expense in expenses) {
      if (balances.containsKey(expense.paidBy)) {
        balances[expense.paidBy] = balances[expense.paidBy]! + expense.amount;
      }
      if (expense.splitAmounts != null && expense.splitAmounts!.isNotEmpty) {
        for (final entry in expense.splitAmounts!.entries) {
          if (balances.containsKey(entry.key)) {
            balances[entry.key] = balances[entry.key]! - entry.value;
          }
        }
      } else if (expense.splitWith.isNotEmpty) {
        final share = expense.amount / expense.splitWith.length;
        for (final memberId in expense.splitWith) {
          if (balances.containsKey(memberId)) {
            balances[memberId] = balances[memberId]! - share;
          }
        }
      }
    }

    final memberMap = {for (final m in members) m.id: m};
    final Map<String, double> creditors = {};
    final Map<String, double> debtors = {};

    balances.forEach((id, balance) {
      if (balance > 0.01) creditors[id] = balance;
      if (balance < -0.01) debtors[id] = -balance;
    });

    final transactions = <SettlementTransaction>[];
    final creditorIds = creditors.keys.toList();
    final debtorIds = debtors.keys.toList();

    int i = 0, j = 0;
    while (i < creditorIds.length && j < debtorIds.length) {
      final cId = creditorIds[i];
      final dId = debtorIds[j];
      final settle = min(creditors[cId]!, debtors[dId]!);

      transactions.add(SettlementTransaction(
        fromId: dId,
        fromName: memberMap[dId]?.name ?? dId,
        toId: cId,
        toName: memberMap[cId]?.name ?? cId,
        amount: settle,
      ));

      creditors[cId] = creditors[cId]! - settle;
      debtors[dId] = debtors[dId]! - settle;

      if (creditors[cId]! < 0.01) i++;
      if (debtors[dId]! < 0.01) j++;
    }

    return SettlementSummary(
      totalExpenses: total,
      perPersonShare: perPerson,
      balances: balances,
      transactions: transactions,
    );
  }
}
