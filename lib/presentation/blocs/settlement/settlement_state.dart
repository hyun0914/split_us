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
  /// 실패 직전까지 로드돼 있던 정산 완료 기록. CRUD/스트림 오류로 완료
  /// 체크마크가 사라지지 않도록 이전 값을 유지하기 위해 사용.
  final List<SettlementRecordModel>? previousRecords;
  const SettlementError(this.message, {this.previousRecords});
  @override
  List<Object?> get props => [message, previousRecords];
}
