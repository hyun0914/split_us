import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// 개발/테스트용 시나리오 데이터를 Firestore에 직접 생성하고 삭제하는 서비스.
/// BLoC/Repository 레이어를 거치지 않고 Firestore를 직접 사용한다.
class TestDataService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _uid => _auth.currentUser?.uid;

  // ─── 내부 헬퍼 ─────────────────────────────────────────────────────────────

  Future<String?> _createGroup(String name, String description) async {
    final uid = _uid;
    if (uid == null) return null;
    final ref = await _db.collection('groups').add({
      'name': name,
      'description': description,
      'ownerId': uid,
      'createdAt': Timestamp.now(),
    });
    return ref.id;
  }

  Future<String> _addMember(String groupId, String name) async {
    final ref = await _db
        .collection('groups')
        .doc(groupId)
        .collection('members')
        .add({'name': name, 'joinedAt': Timestamp.now()});
    return ref.id;
  }

  Future<void> _addExpense({
    required String groupId,
    required String title,
    required double amount,
    required String paidBy,
    required List<String> splitWith,
  }) async {
    await _db.collection('expenses').add({
      'groupId': groupId,
      'title': title,
      'amount': amount,
      'paidBy': paidBy,
      'splitWith': splitWith,
      'createdAt': Timestamp.now(),
    });
  }

  // ─── 시나리오 ───────────────────────────────────────────────────────────────

  /// 제주도 여행 (4명, 지출 8건) — 복잡한 정산 시나리오
  Future<void> createJejuScenario() async {
    final groupId = await _createGroup('제주도 여행', '24년 봄 여행');
    if (groupId == null) return;

    final minjun = await _addMember(groupId, '민준');
    final seoyeon = await _addMember(groupId, '서연');
    final jiho = await _addMember(groupId, '지호');
    final yerin = await _addMember(groupId, '예린');
    final all = [minjun, seoyeon, jiho, yerin];

    await _addExpense(groupId: groupId, title: '숙박비 (2박)', amount: 480000, paidBy: minjun, splitWith: all);
    await _addExpense(groupId: groupId, title: '제주 흑돼지', amount: 160000, paidBy: seoyeon, splitWith: all);
    await _addExpense(groupId: groupId, title: '렌트카', amount: 200000, paidBy: jiho, splitWith: all);
    await _addExpense(groupId: groupId, title: '성산일출봉 입장료', amount: 40000, paidBy: yerin, splitWith: all);
    await _addExpense(groupId: groupId, title: '점심 (고기국수)', amount: 56000, paidBy: minjun, splitWith: all);
    await _addExpense(groupId: groupId, title: '카페', amount: 28000, paidBy: seoyeon, splitWith: [minjun, seoyeon, jiho]);
    await _addExpense(groupId: groupId, title: '편의점', amount: 35000, paidBy: jiho, splitWith: [jiho, yerin]);
    await _addExpense(groupId: groupId, title: '공항 밥', amount: 72000, paidBy: minjun, splitWith: all);
  }

  /// 팀 회식 (3명, 지출 3건) — 단순 시나리오
  Future<void> createHoesikScenario() async {
    final groupId = await _createGroup('팀 회식', '24년 Q1 회식');
    if (groupId == null) return;

    final cheolsu = await _addMember(groupId, '철수');
    final younghee = await _addMember(groupId, '영희');
    final minsu = await _addMember(groupId, '민수');
    final all = [cheolsu, younghee, minsu];

    await _addExpense(groupId: groupId, title: '삼겹살', amount: 90000, paidBy: cheolsu, splitWith: all);
    await _addExpense(groupId: groupId, title: '2차 맥주', amount: 45000, paidBy: younghee, splitWith: all);
    await _addExpense(groupId: groupId, title: '택시비', amount: 18000, paidBy: minsu, splitWith: [minsu, cheolsu]);
  }

  /// 빠른 테스트 (2명, 지출 1건)
  Future<void> createSimpleScenario() async {
    final groupId = await _createGroup('간단 테스트', '2명 더치페이');
    if (groupId == null) return;

    final memberA = await _addMember(groupId, 'A');
    final memberB = await _addMember(groupId, 'B');

    await _addExpense(
      groupId: groupId,
      title: '커피',
      amount: 10000,
      paidBy: memberA,
      splitWith: [memberA, memberB],
    );
  }

  // ─── 데이터 삭제 ─────────────────────────────────────────────────────────────

  /// ownerId가 없는 레거시 데이터 삭제 (인증 도입 이전 생성 데이터)
  Future<int> deleteLegacyData() async {
    // ownerId 필드가 없거나 빈 문자열인 그룹 조회
    final snap = await _db.collection('groups').get();
    int count = 0;
    for (final doc in snap.docs) {
      final ownerId = doc.data()['ownerId'] as String?;
      if (ownerId == null || ownerId.isEmpty) {
        final members = await doc.reference.collection('members').get();
        for (final m in members.docs) {
          await m.reference.delete();
        }
        final expenses = await _db
            .collection('expenses')
            .where('groupId', isEqualTo: doc.id)
            .get();
        for (final e in expenses.docs) {
          await e.reference.delete();
        }
        await doc.reference.delete();
        count++;
      }
    }
    return count;
  }

  /// 현재 유저의 모든 그룹·멤버·지출 삭제. 삭제된 그룹 수 반환.
  Future<int> deleteAllMyData() async {
    final uid = _uid;
    if (uid == null) return 0;

    final groups = await _db
        .collection('groups')
        .where('ownerId', isEqualTo: uid)
        .get();

    int deletedGroups = 0;
    for (final group in groups.docs) {
      // 멤버 하위 컬렉션 삭제
      final members = await group.reference.collection('members').get();
      for (final m in members.docs) {
        await m.reference.delete();
      }

      // 이 그룹에 속한 지출 삭제
      final expenses = await _db
          .collection('expenses')
          .where('groupId', isEqualTo: group.id)
          .get();
      for (final e in expenses.docs) {
        await e.reference.delete();
      }

      await group.reference.delete();
      deletedGroups++;
    }
    return deletedGroups;
  }
}
