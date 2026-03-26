class SettlementTransaction {
  final String fromId;
  final String fromName;
  final String toId;
  final String toName;
  final double amount;

  const SettlementTransaction({
    required this.fromId,
    required this.fromName,
    required this.toId,
    required this.toName,
    required this.amount,
  });
}

class SettlementSummary {
  final double totalExpenses;
  final double perPersonShare;
  final Map<String, double> balances; // memberId -> net balance
  final List<SettlementTransaction> transactions;

  const SettlementSummary({
    required this.totalExpenses,
    required this.perPersonShare,
    required this.balances,
    required this.transactions,
  });

  factory SettlementSummary.empty() => const SettlementSummary(
        totalExpenses: 0,
        perPersonShare: 0,
        balances: {},
        transactions: [],
      );
}
