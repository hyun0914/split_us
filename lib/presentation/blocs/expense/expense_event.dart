import 'package:equatable/equatable.dart';
import 'package:split_us/data/models/expense_model.dart';

abstract class ExpenseEvent extends Equatable {
  const ExpenseEvent();
  @override
  List<Object?> get props => [];
}

class LoadExpenses extends ExpenseEvent {
  final String groupId;
  const LoadExpenses(this.groupId);
  @override
  List<Object?> get props => [groupId];
}

class AddExpense extends ExpenseEvent {
  final ExpenseModel expense;
  const AddExpense(this.expense);
  @override
  List<Object?> get props => [expense.title];
}

class UpdateExpense extends ExpenseEvent {
  final ExpenseModel expense;
  const UpdateExpense(this.expense);
  @override
  List<Object?> get props => [expense.id];
}

class DeleteExpense extends ExpenseEvent {
  final String groupId;
  final String expenseId;
  const DeleteExpense({required this.groupId, required this.expenseId});
  @override
  List<Object?> get props => [groupId, expenseId];
}

class ExpensesDataReceived extends ExpenseEvent {
  final List<ExpenseModel> expenses;
  const ExpensesDataReceived(this.expenses);
  @override
  List<Object?> get props => [expenses];
}

class ExpensesErrorReceived extends ExpenseEvent {
  final String message;
  const ExpensesErrorReceived(this.message);
  @override
  List<Object?> get props => [message];
}
