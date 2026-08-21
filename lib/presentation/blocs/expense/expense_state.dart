import 'package:equatable/equatable.dart';
import 'package:split_us/data/models/expense_model.dart';

abstract class ExpenseState extends Equatable {
  const ExpenseState();
  @override
  List<Object?> get props => [];
}

class ExpenseInitial extends ExpenseState {}

class ExpenseLoading extends ExpenseState {}

class ExpenseLoaded extends ExpenseState {
  final List<ExpenseModel> expenses;
  const ExpenseLoaded(this.expenses);
  @override
  List<Object?> get props => [expenses];
}

class ExpenseError extends ExpenseState {
  final String message;
  /// 실패 직전까지 로드돼 있던 목록. CRUD/스트림 오류로 화면 전체를
  /// 에러로 덮지 않고 기존 목록을 유지하기 위해 사용.
  final List<ExpenseModel>? previousExpenses;
  const ExpenseError(this.message, {this.previousExpenses});
  @override
  List<Object?> get props => [message, previousExpenses];
}
