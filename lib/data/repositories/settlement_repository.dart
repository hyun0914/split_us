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

  /// fromId/toId/amount가 동일한 완료 기록이 이미 있으면 새로 추가하지 않는다.
  /// (연속 클릭·재시도로 인한 중복 정산 레코드 방지)
  Future<void> addRecord(
      String groupId, SettlementRecordModel record) async {
    final existing = await _ref(groupId)
        .where('fromId', isEqualTo: record.fromId)
        .where('toId', isEqualTo: record.toId)
        .where('amount', isEqualTo: record.amount)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) return;

    await _ref(groupId).add(record.toFirestore());
  }

  Future<void> deleteRecord(String groupId, String recordId) async {
    await _ref(groupId).doc(recordId).delete();
  }
}
