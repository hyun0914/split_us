import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/data/repositories/group_repository.dart';
import 'group_event.dart';
import 'group_state.dart';

class GroupBloc extends Bloc<GroupEvent, GroupState> {
  final GroupRepository _repo;
  StreamSubscription? _sub;
  String? _userId; // LoadGroups 이후 AddGroup 등에서 사용

  GroupBloc(this._repo) : super(GroupInitial()) {
    on<LoadGroups>(_onLoad);
    on<AddGroup>(_onAdd);
    on<UpdateGroup>(_onUpdate);
    on<DeleteGroup>(_onDelete);
    on<GroupsDataReceived>(
        (event, emit) => emit(GroupLoaded(event.groups)));
    on<GroupsErrorReceived>(
        (event, emit) => emit(GroupError(event.message)));
  }

  void _onLoad(LoadGroups event, Emitter<GroupState> emit) {
    _userId = event.userId;
    emit(GroupLoading());
    _sub?.cancel();
    _sub = _repo.watchGroups(_userId!).listen(
      (groups) => add(GroupsDataReceived(groups)),
      onError: (e) => add(GroupsErrorReceived(e.toString())),
    );
  }

  Future<void> _onAdd(AddGroup event, Emitter<GroupState> emit) async {
    if (_userId == null) return;
    try {
      await _repo.addGroup(event.name, event.description, _userId!);
    } catch (e) {
      emit(GroupError(e.toString()));
    }
  }

  Future<void> _onUpdate(UpdateGroup event, Emitter<GroupState> emit) async {
    try {
      await _repo.updateGroup(event.group);
    } catch (e) {
      emit(GroupError(e.toString()));
    }
  }

  Future<void> _onDelete(DeleteGroup event, Emitter<GroupState> emit) async {
    try {
      await _repo.deleteGroup(event.groupId);
    } catch (e) {
      emit(GroupError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
