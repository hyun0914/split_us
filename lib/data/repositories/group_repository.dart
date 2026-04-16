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

  Future<void> deleteGroup(String groupId) async {
    await _collection.doc(groupId).delete();
  }
}
