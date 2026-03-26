import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_us/data/models/member_model.dart';

class MemberRepository {
  CollectionReference<Map<String, dynamic>> _members(String groupId) =>
      FirebaseFirestore.instance
          .collection('groups')
          .doc(groupId)
          .collection('members');

  Stream<List<MemberModel>> watchMembers(String groupId) {
    return _members(groupId)
        .orderBy('joinedAt')
        .snapshots()
        .map((snap) => snap.docs.map(MemberModel.fromFirestore).toList());
  }

  Future<void> addMember(String groupId, String name) async {
    await _members(groupId).add({
      'name': name,
      'joinedAt': Timestamp.now(),
    });
  }

  Future<void> updateMember(String groupId, MemberModel member) async {
    await _members(groupId).doc(member.id).update({'name': member.name});
  }

  Future<void> deleteMember(String groupId, String memberId) async {
    await _members(groupId).doc(memberId).delete();
  }
}
