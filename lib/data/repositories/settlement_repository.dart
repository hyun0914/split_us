import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_us/data/models/settlement_record_model.dart';

class SettlementRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _ref(String groupId) =>
      _db.collection('groups').doc(groupId).collection('settlement_records');

  Stream<List<SettlementRecordModel>> watchRecords(String groupId) {
    return _ref(groupId).snapshots().map(
          (snap) =>
              snap.docs.map(SettlementRecordModel.fromFirestore).toList(),
        );
  }

  Future<void> addRecord(
      String groupId, SettlementRecordModel record) async {
    await _ref(groupId).add(record.toFirestore());
  }

  Future<void> deleteRecord(String groupId, String recordId) async {
    await _ref(groupId).doc(recordId).delete();
  }
}
