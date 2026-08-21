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

  /// 멤버 삭제 + 연관 지출 정리
  /// - paidBy == memberId 인 지출 → 삭제
  /// - splitWith에 포함된 지출 → 해당 멤버만 제거
  Future<void> deleteMember(String groupId, String memberId) async {
    final expensesRef = FirebaseFirestore.instance
        .collection('groups')
        .doc(groupId)
        .collection('expenses');

    // 1. 이 멤버가 결제한 지출 삭제
    final paidBySnap = await expensesRef
        .where('paidBy', isEqualTo: memberId)
        .get();
    for (final doc in paidBySnap.docs) {
      await doc.reference.delete();
    }

    // 2. splitWith에 포함된 지출에서 해당 멤버 제거 (splitAmounts도 함께 정리)
    final splitWithSnap = await expensesRef
        .where('splitWith', arrayContains: memberId)
        .get();
    for (final doc in splitWithSnap.docs) {
      final updated = List<String>.from(doc.data()['splitWith'] as List)
        ..remove(memberId);
      final update = <String, dynamic>{'splitWith': updated};

      final splitAmounts = doc.data()['splitAmounts'];
      if (splitAmounts != null) {
        final updatedAmounts = Map<String, dynamic>.from(
          splitAmounts as Map,
        )..remove(memberId);
        update['splitAmounts'] = updatedAmounts.isEmpty
            ? FieldValue.delete()
            : updatedAmounts;
      }

      await doc.reference.update(update);
    }

    // 3. 멤버 삭제
    await _members(groupId).doc(memberId).delete();
  }
}
