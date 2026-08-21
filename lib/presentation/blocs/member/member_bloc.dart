import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/data/models/member_model.dart';
import 'package:split_us/data/repositories/member_repository.dart';
import 'member_event.dart';
import 'member_state.dart';

class MemberBloc extends Bloc<MemberEvent, MemberState> {
  final MemberRepository _repo;
  StreamSubscription? _sub;

  MemberBloc(this._repo) : super(MemberInitial()) {
    on<LoadMembers>(_onLoad);
    on<AddMember>(_onAdd);
    on<UpdateMember>(_onUpdate);
    on<DeleteMember>(_onDelete);
    on<MembersDataReceived>(
        (event, emit) => emit(MemberLoaded(event.members)));
    on<MembersErrorReceived>(
        (event, emit) => emit(MemberError(event.message,
            previousMembers: _previousMembers)));
  }

  List<MemberModel>? get _previousMembers =>
      state is MemberLoaded ? (state as MemberLoaded).members : null;

  void _onLoad(LoadMembers event, Emitter<MemberState> emit) {
    emit(MemberLoading());
    _sub?.cancel();
    _sub = _repo.watchMembers(event.groupId).listen(
      (members) => add(MembersDataReceived(members)),
      onError: (e) => add(MembersErrorReceived(e.toString())),
    );
  }

  Future<void> _onAdd(AddMember event, Emitter<MemberState> emit) async {
    try {
      await _repo.addMember(event.groupId, event.name);
    } catch (e) {
      emit(MemberError(e.toString(), previousMembers: _previousMembers));
    }
  }

  Future<void> _onUpdate(
      UpdateMember event, Emitter<MemberState> emit) async {
    try {
      await _repo.updateMember(event.groupId, event.member);
    } catch (e) {
      emit(MemberError(e.toString(), previousMembers: _previousMembers));
    }
  }

  Future<void> _onDelete(
      DeleteMember event, Emitter<MemberState> emit) async {
    try {
      await _repo.deleteMember(event.groupId, event.memberId);
    } catch (e) {
      emit(MemberError(e.toString(), previousMembers: _previousMembers));
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
