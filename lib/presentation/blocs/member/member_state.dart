import 'package:equatable/equatable.dart';
import 'package:split_us/data/models/member_model.dart';

abstract class MemberState extends Equatable {
  const MemberState();
  @override
  List<Object?> get props => [];
}

class MemberInitial extends MemberState {}

class MemberLoading extends MemberState {}

class MemberLoaded extends MemberState {
  final List<MemberModel> members;
  const MemberLoaded(this.members);
  @override
  List<Object?> get props => [members];
}

class MemberError extends MemberState {
  final String message;
  /// 실패 직전까지 로드돼 있던 목록. CRUD/스트림 오류로 화면 전체를
  /// 에러로 덮지 않고 기존 목록을 유지하기 위해 사용.
  final List<MemberModel>? previousMembers;
  const MemberError(this.message, {this.previousMembers});
  @override
  List<Object?> get props => [message, previousMembers];
}
