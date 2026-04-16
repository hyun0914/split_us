import 'package:equatable/equatable.dart';
import 'package:split_us/data/models/group_model.dart';

abstract class GroupEvent extends Equatable {
  const GroupEvent();
  @override
  List<Object?> get props => [];
}

class LoadGroups extends GroupEvent {
  final String userId;
  const LoadGroups(this.userId);
  @override
  List<Object?> get props => [userId];
}

class AddGroup extends GroupEvent {
  final String name;
  final String description;
  const AddGroup({required this.name, required this.description});
  @override
  List<Object?> get props => [name, description];
}

class UpdateGroup extends GroupEvent {
  final GroupModel group;
  const UpdateGroup(this.group);
  @override
  List<Object?> get props => [group.id];
}

class DeleteGroup extends GroupEvent {
  final String groupId;
  const DeleteGroup(this.groupId);
  @override
  List<Object?> get props => [groupId];
}

class GroupsDataReceived extends GroupEvent {
  final List<GroupModel> groups;
  const GroupsDataReceived(this.groups);
  @override
  List<Object?> get props => [groups];
}

class GroupsErrorReceived extends GroupEvent {
  final String message;
  const GroupsErrorReceived(this.message);
  @override
  List<Object?> get props => [message];
}
