import 'package:equatable/equatable.dart';
import 'package:split_us/data/models/member_model.dart';

abstract class MemberEvent extends Equatable {
  const MemberEvent();
  @override
  List<Object?> get props => [];
}

class LoadMembers extends MemberEvent {
  final String groupId;
  const LoadMembers(this.groupId);
  @override
  List<Object?> get props => [groupId];
}

class AddMember extends MemberEvent {
  final String groupId;
  final String name;
  const AddMember({required this.groupId, required this.name});
  @override
  List<Object?> get props => [groupId, name];
}

class UpdateMember extends MemberEvent {
  final String groupId;
  final MemberModel member;
  const UpdateMember({required this.groupId, required this.member});
  @override
  List<Object?> get props => [groupId, member.id];
}

class DeleteMember extends MemberEvent {
  final String groupId;
  final String memberId;
  const DeleteMember({required this.groupId, required this.memberId});
  @override
  List<Object?> get props => [groupId, memberId];
}

class MembersDataReceived extends MemberEvent {
  final List<MemberModel> members;
  const MembersDataReceived(this.members);
  @override
  List<Object?> get props => [members];
}

class MembersErrorReceived extends MemberEvent {
  final String message;
  const MembersErrorReceived(this.message);
  @override
  List<Object?> get props => [message];
}
