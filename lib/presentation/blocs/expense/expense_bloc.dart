import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/data/models/expense_model.dart';
import 'package:split_us/data/repositories/expense_repository.dart';
import 'expense_event.dart';
import 'expense_state.dart';

class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  final ExpenseRepository _repo;
  StreamSubscription? _sub;

  ExpenseBloc(this._repo) : super(ExpenseInitial()) {
    on<LoadExpenses>(_onLoad);
    on<AddExpense>(_onAdd);
    on<UpdateExpense>(_onUpdate);
    on<DeleteExpense>(_onDelete);
    on<ExpensesDataReceived>(
        (event, emit) => emit(ExpenseLoaded(event.expenses)));
    on<ExpensesErrorReceived>(
        (event, emit) => emit(ExpenseError(event.message,
            previousExpenses: _previousExpenses)));
  }

  List<ExpenseModel>? get _previousExpenses =>
      state is ExpenseLoaded ? (state as ExpenseLoaded).expenses : null;

  void _onLoad(LoadExpenses event, Emitter<ExpenseState> emit) {
    emit(ExpenseLoading());
    _sub?.cancel();
    _sub = _repo.watchExpenses(event.groupId).listen(
      (expenses) => add(ExpensesDataReceived(expenses)),
      onError: (e) => add(ExpensesErrorReceived(e.toString())),
    );
  }

  Future<void> _onAdd(AddExpense event, Emitter<ExpenseState> emit) async {
    try {
      await _repo.addExpense(event.expense);
    } catch (e) {
      emit(ExpenseError(e.toString(), previousExpenses: _previousExpenses));
    }
  }

  Future<void> _onUpdate(
      UpdateExpense event, Emitter<ExpenseState> emit) async {
    try {
      await _repo.updateExpense(event.expense);
    } catch (e) {
      emit(ExpenseError(e.toString(), previousExpenses: _previousExpenses));
    }
  }

  Future<void> _onDelete(
      DeleteExpense event, Emitter<ExpenseState> emit) async {
    try {
      await _repo.deleteExpense(event.groupId, event.expenseId);
    } catch (e) {
      emit(ExpenseError(e.toString(), previousExpenses: _previousExpenses));
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
