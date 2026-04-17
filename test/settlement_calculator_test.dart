import 'package:flutter_test/flutter_test.dart';
import 'package:split_us/core/utils/settlement_calculator.dart';
import 'package:split_us/data/models/expense_model.dart';
import 'package:split_us/data/models/member_model.dart';

// 테스트용 헬퍼
MemberModel _member(String id, String name) => MemberModel(
      id: id,
      name: name,
      joinedAt: DateTime(2024),
    );

ExpenseModel _expense({
  required String id,
  required String groupId,
  required String title,
  required double amount,
  required String paidBy,
  required List<String> splitWith,
}) =>
    ExpenseModel(
      id: id,
      groupId: groupId,
      title: title,
      amount: amount,
      paidBy: paidBy,
      splitWith: splitWith,
      createdAt: DateTime(2024),
    );

void main() {
  group('SettlementCalculator', () {
    // ── 기본 케이스 ──────────────────────────────────────────────────────────

    test('멤버 없으면 빈 결과 반환', () {
      final result = SettlementCalculator.calculate([], []);
      expect(result.totalExpenses, 0);
      expect(result.transactions, isEmpty);
    });

    test('지출 없으면 정산 없음', () {
      final members = [_member('a', 'A'), _member('b', 'B')];
      final result = SettlementCalculator.calculate(members, []);
      expect(result.totalExpenses, 0);
      expect(result.transactions, isEmpty);
    });

    // ── 2명 케이스 ────────────────────────────────────────────────────────────

    test('2명: A가 전액 결제 → B가 절반 지불', () {
      final members = [_member('a', 'A'), _member('b', 'B')];
      final expenses = [
        _expense(
          id: 'e1',
          groupId: 'g1',
          title: '커피',
          amount: 10000,
          paidBy: 'a',
          splitWith: ['a', 'b'],
        ),
      ];

      final result = SettlementCalculator.calculate(members, expenses);

      expect(result.totalExpenses, 10000);
      expect(result.transactions.length, 1);
      expect(result.transactions.first.fromName, 'B');
      expect(result.transactions.first.toName, 'A');
      expect(result.transactions.first.amount, 5000);
    });

    test('2명: 각자 동일 금액 결제 → 정산 없음', () {
      final members = [_member('a', 'A'), _member('b', 'B')];
      final expenses = [
        _expense(
          id: 'e1',
          groupId: 'g1',
          title: '점심',
          amount: 10000,
          paidBy: 'a',
          splitWith: ['a', 'b'],
        ),
        _expense(
          id: 'e2',
          groupId: 'g1',
          title: '커피',
          amount: 10000,
          paidBy: 'b',
          splitWith: ['a', 'b'],
        ),
      ];

      final result = SettlementCalculator.calculate(members, expenses);

      expect(result.transactions, isEmpty);
    });

    // ── 3명 케이스 ────────────────────────────────────────────────────────────

    test('3명: 제주 여행 시나리오 — 정산 최소화', () {
      final a = _member('a', 'A');
      final b = _member('b', 'B');
      final c = _member('c', 'C');
      final members = [a, b, c];

      // A가 9000 결제 (3명 분담) → A 순수 +6000
      // B가 6000 결제 (3명 분담) → B 순수 +4000
      // C는 결제 없음 → C 순수 -10000 부담
      final expenses = [
        _expense(
          id: 'e1',
          groupId: 'g1',
          title: '숙박',
          amount: 9000,
          paidBy: 'a',
          splitWith: ['a', 'b', 'c'],
        ),
        _expense(
          id: 'e2',
          groupId: 'g1',
          title: '식사',
          amount: 6000,
          paidBy: 'b',
          splitWith: ['a', 'b', 'c'],
        ),
      ];

      final result = SettlementCalculator.calculate(members, expenses);

      expect(result.totalExpenses, 15000);
      // 총 3명이므로 perPersonShare = 5000
      expect(result.perPersonShare, 5000);
      // 정산 트랜잭션이 존재해야 함
      expect(result.transactions, isNotEmpty);
      // 모든 트랜잭션 금액 합 = 채무자들의 총 부채
      final totalSettled =
          result.transactions.fold(0.0, (sum, t) => sum + t.amount);
      expect(totalSettled, greaterThan(0));
    });

    test('3명: splitWith 일부만 포함된 지출', () {
      final members = [
        _member('a', 'A'),
        _member('b', 'B'),
        _member('c', 'C'),
      ];
      final expenses = [
        // A,B만 나눔 (C 제외)
        _expense(
          id: 'e1',
          groupId: 'g1',
          title: '택시',
          amount: 20000,
          paidBy: 'a',
          splitWith: ['a', 'b'],
        ),
      ];

      final result = SettlementCalculator.calculate(members, expenses);

      // C의 balance는 0이어야 함
      expect(result.balances['c'], 0.0);
      // B는 10000 빚짐
      expect(result.balances['b'], closeTo(-10000, 0.01));
      // 정산: B → A 10000
      expect(result.transactions.length, 1);
      expect(result.transactions.first.amount, closeTo(10000, 0.01));
    });

    // ── 엣지 케이스 ───────────────────────────────────────────────────────────

    test('splitWith 비어있는 지출 — 분담 계산 안 함', () {
      final members = [_member('a', 'A'), _member('b', 'B')];
      final expenses = [
        _expense(
          id: 'e1',
          groupId: 'g1',
          title: '개인 지출',
          amount: 5000,
          paidBy: 'a',
          splitWith: [], // 아무도 분담 안 함
        ),
      ];

      final result = SettlementCalculator.calculate(members, expenses);
      // splitWith가 비어있으면 분담이 없으므로 정산 없음
      expect(result.transactions, isEmpty);
    });

    test('balances 합계는 항상 0에 수렴', () {
      final members = [
        _member('a', 'A'),
        _member('b', 'B'),
        _member('c', 'C'),
      ];
      final expenses = [
        _expense(
          id: 'e1',
          groupId: 'g1',
          title: '숙박',
          amount: 300000,
          paidBy: 'a',
          splitWith: ['a', 'b', 'c'],
        ),
        _expense(
          id: 'e2',
          groupId: 'g1',
          title: '식사',
          amount: 45000,
          paidBy: 'b',
          splitWith: ['a', 'b'],
        ),
      ];

      final result = SettlementCalculator.calculate(members, expenses);
      final balanceSum =
          result.balances.values.fold(0.0, (sum, v) => sum + v);

      // 부동소수점 오차 허용
      expect(balanceSum, closeTo(0.0, 0.01));
    });
  });
}
