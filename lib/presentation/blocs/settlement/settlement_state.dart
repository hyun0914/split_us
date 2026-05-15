import 'package:equatable/equatable.dart';
import 'package:split_us/data/models/settlement_record_model.dart';

abstract class SettlementState extends Equatable {
  const SettlementState();
  @override
  List<Object?> get props => [];
}

class SettlementInitial extends SettlementState {}

class SettlementLoading extends SettlementState {}

class SettlementLoaded extends SettlementState {
  final List<SettlementRecordModel> records;
  const SettlementLoaded(this.records);
  @override
  List<Object?> get props => [records];
}

class SettlementError extends SettlementState {
  final String message;
  const SettlementError(this.message);
  @override
  List<Object?> get props => [message];
}
