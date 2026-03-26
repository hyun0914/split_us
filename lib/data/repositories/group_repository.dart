import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_us/data/models/group_model.dart';

class GroupRepository {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('groups');

  Stream<List<GroupModel>> watchGroups() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(GroupModel.fromFirestore).toList());
  }

  Future<void> addGroup(String name, String description) async {
    await _collection.add({
      'name': name,
      'description': description,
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
