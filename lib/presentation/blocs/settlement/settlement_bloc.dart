import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/data/models/settlement_record_model.dart';
import 'package:split_us/data/repositories/settlement_repository.dart';
import 'settlement_event.dart';
import 'settlement_state.dart';

class SettlementBloc extends Bloc<SettlementEvent, SettlementState> {
  final SettlementRepository _repo;
  StreamSubscription? _sub;

  SettlementBloc(this._repo) : super(SettlementInitial()) {
    on<LoadSettlementRecords>(_onLoad);
    on<CompleteTransaction>(_onComplete);
    on<UndoTransaction>(_onUndo);
    on<SettlementRecordsReceived>(
        (event, emit) => emit(SettlementLoaded(event.records)));
    on<SettlementRecordsErrorReceived>(
        (event, emit) => emit(SettlementError(event.message,
            previousRecords: _previousRecords)));
  }

  List<SettlementRecordModel>? get _previousRecords =>
      state is SettlementLoaded ? (state as SettlementLoaded).records : null;

  void _onLoad(LoadSettlementRecords event, Emitter<SettlementState> emit) {
    emit(SettlementLoading());
    _sub?.cancel();
    _sub = _repo.watchRecords(event.groupId).listen(
          (records) => add(SettlementRecordsReceived(records)),
          onError: (e) => add(SettlementRecordsErrorReceived(e.toString())),
        );
  }

  Future<void> _onComplete(
      CompleteTransaction event, Emitter<SettlementState> emit) async {
    try {
      final record = SettlementRecordModel(
        id: '',
        fromId: event.fromId,
        toId: event.toId,
        amount: event.amount,
        completedAt: DateTime.now(),
      );
      await _repo.addRecord(event.groupId, record);
    } catch (e) {
      emit(SettlementError(e.toString(), previousRecords: _previousRecords));
    }
  }

  Future<void> _onUndo(
      UndoTransaction event, Emitter<SettlementState> emit) async {
    try {
      await _repo.deleteRecord(event.groupId, event.recordId);
    } catch (e) {
      emit(SettlementError(e.toString(), previousRecords: _previousRecords));
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
