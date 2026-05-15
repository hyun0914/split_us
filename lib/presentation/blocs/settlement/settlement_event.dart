import 'package:equatable/equatable.dart';
import 'package:split_us/data/models/settlement_record_model.dart';

abstract class SettlementEvent extends Equatable {
  const SettlementEvent();
  @override
  List<Object?> get props => [];
}

class LoadSettlementRecords extends SettlementEvent {
  final String groupId;
  const LoadSettlementRecords(this.groupId);
  @override
  List<Object?> get props => [groupId];
}

class CompleteTransaction extends SettlementEvent {
  final String groupId;
  final String fromId;
  final String toId;
  final double amount;
  const CompleteTransaction({
    required this.groupId,
    required this.fromId,
    required this.toId,
    required this.amount,
  });
  @override
  List<Object?> get props => [groupId, fromId, toId, amount];
}

class UndoTransaction extends SettlementEvent {
  final String groupId;
  final String recordId;
  const UndoTransaction({required this.groupId, required this.recordId});
  @override
  List<Object?> get props => [groupId, recordId];
}

class SettlementRecordsReceived extends SettlementEvent {
  final List<SettlementRecordModel> records;
  const SettlementRecordsReceived(this.records);
  @override
  List<Object?> get props => [records];
}

class SettlementRecordsErrorReceived extends SettlementEvent {
  final String message;
  const SettlementRecordsErrorReceived(this.message);
  @override
  List<Object?> get props => [message];
}
