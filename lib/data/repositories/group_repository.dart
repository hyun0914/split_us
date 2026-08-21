import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_us/data/models/group_model.dart';

class GroupRepository {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('groups');

  /// 로그인한 사용자 소유의 그룹만 스트리밍 (최신순 정렬은 앱에서 처리)
  /// where + orderBy 복합 인덱스 없이도 동작하도록 정렬을 클라이언트에서 수행
  Stream<List<GroupModel>> watchGroups(String userId) {
    return _collection
        .where('ownerId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          final groups = snap.docs.map(GroupModel.fromFirestore).toList();
          groups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return groups;
        });
  }

  Future<void> addGroup(
    String name,
    String description,
    String ownerId,
  ) async {
    await _collection.add({
      'name': name,
      'description': description,
      'ownerId': ownerId,
      'createdAt': Timestamp.now(),
    });
  }

  Future<void> updateGroup(GroupModel group) async {
    await _collection.doc(group.id).update({
      'name': group.name,
      'description': group.description,
    });
  }

  /// 그룹과 하위 컬렉션(members, expenses, settlement_records)을 모두 삭제
  Future<void> deleteGroup(String groupId) async {
    final groupRef = _collection.doc(groupId);
    await _deleteSubcollection(groupRef.collection('members'));
    await _deleteSubcollection(groupRef.collection('expenses'));
    await _deleteSubcollection(groupRef.collection('settlement_records'));
    await groupRef.delete();
  }

  Future<void> _deleteSubcollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    final snap = await collection.get();
    if (snap.docs.isEmpty) return;

    // Firestore 배치는 최대 500건까지만 지원하므로 청크로 나눠 커밋
    const chunkSize = 500;
    for (var i = 0; i < snap.docs.length; i += chunkSize) {
      final chunk = snap.docs.skip(i).take(chunkSize);
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in chunk) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
