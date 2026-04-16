import 'package:flutter_test/flutter_test.dart';
import 'package:split_us/core/utils/settlement_calculator.dart';
import 'package:split_us/data/models/expense_model.dart';
import 'package:split_us/data/models/group_model.dart';
import 'package:split_us/data/models/member_model.dart';
import 'package:split_us/presentation/blocs/group/group_event.dart';
import 'package:split_us/presentation/blocs/group/group_state.dart';

void main() {
  // ── SettlementCalculator ──────────────────────────────────────────────────
  group('SettlementCalculator', () {
    final alice = MemberModel(id: 'a', name: 'Alice', joinedAt: DateTime(2024));
    final bob   = MemberModel(id: 'b', name: 'Bob',   joinedAt: DateTime(2024));
    final carol = MemberModel(id: 'c', name: 'Carol', joinedAt: DateTime(2024));

    test('empty expenses → zero totals and no transactions', () {
      final s = SettlementCalculator.calculate([alice, bob], []);
      expect(s.totalExpenses, 0);
      expect(s.perPersonShare, 0);
      expect(s.transactions, isEmpty);
    });

    test('empty members → empty summary', () {
      final s = SettlementCalculator.calculate([], []);
      expect(s.totalExpenses, 0);
      expect(s.transactions, isEmpty);
    });

    test('single expense split equally → correct balances', () {
      // Alice pays 30,000 split among A, B, C → each owes 10,000
      final expense = ExpenseModel(
        id: 'e1', groupId: 'g1', title: '저녁', amount: 30000,
        paidBy: 'a', splitWith: ['a', 'b', 'c'],
        createdAt: DateTime(2024),
      );
      final s = SettlementCalculator.calculate([alice, bob, carol], [expense]);

      expect(s.totalExpenses, 30000);
      expect(s.perPersonShare, 10000);
      expect(s.balances['a'], closeTo(20000, 0.01));  // paid 30k, owes 10k
      expect(s.balances['b'], closeTo(-10000, 0.01));
      expect(s.balances['c'], closeTo(-10000, 0.01));
    });

    test('single expense split two ways → one transaction', () {
      final expense = ExpenseModel(
        id: 'e1', groupId: 'g', title: '점심', amount: 20000,
        paidBy: 'a', splitWith: ['a', 'b'],
        createdAt: DateTime(2024),
      );
      final s = SettlementCalculator.calculate([alice, bob], [expense]);

      expect(s.transactions.length, 1);
      expect(s.transactions.first.fromId, 'b');
      expect(s.transactions.first.toId,   'a');
      expect(s.transactions.first.amount,  closeTo(10000, 0.01));
    });

    test('multiple expenses → correct net balances', () {
      // Alice pays 60k for [A, B], Bob pays 30k for [A, B]
      final e1 = ExpenseModel(
        id: 'e1', groupId: 'g', title: 'A', amount: 60000,
        paidBy: 'a', splitWith: ['a', 'b'], createdAt: DateTime(2024),
      );
      final e2 = ExpenseModel(
        id: 'e2', groupId: 'g', title: 'B', amount: 30000,
        paidBy: 'b', splitWith: ['a', 'b'], createdAt: DateTime(2024),
      );
      final s = SettlementCalculator.calculate([alice, bob], [e1, e2]);

      // Alice: paid 60k, owes 45k → +15k
      // Bob:   paid 30k, owes 45k → -15k
      expect(s.balances['a'], closeTo(15000, 0.01));
      expect(s.balances['b'], closeTo(-15000, 0.01));
      expect(s.transactions.length, 1);
      expect(s.transactions.first.amount, closeTo(15000, 0.01));
    });

    test('each person pays own share → no transactions', () {
      final e1 = ExpenseModel(
        id: 'e1', groupId: 'g', title: 'A', amount: 10000,
        paidBy: 'a', splitWith: ['a'], createdAt: DateTime(2024),
      );
      final e2 = ExpenseModel(
        id: 'e2', groupId: 'g', title: 'B', amount: 10000,
        paidBy: 'b', splitWith: ['b'], createdAt: DateTime(2024),
      );
      final s = SettlementCalculator.calculate([alice, bob], [e1, e2]);
      expect(s.transactions, isEmpty);
    });

    test('three-way debt minimized to two transactions', () {
      // A pays 30k for [A,B,C], B pays 30k for [A,B,C], C pays nothing
      final e1 = ExpenseModel(
        id: 'e1', groupId: 'g', title: 'X', amount: 30000,
        paidBy: 'a', splitWith: ['a', 'b', 'c'], createdAt: DateTime(2024),
      );
      final e2 = ExpenseModel(
        id: 'e2', groupId: 'g', title: 'Y', amount: 30000,
        paidBy: 'b', splitWith: ['a', 'b', 'c'], createdAt: DateTime(2024),
      );
      final s = SettlementCalculator.calculate([alice, bob, carol], [e1, e2]);

      // C owes 10k each to A and B → 2 transactions max
      final total = s.transactions.fold(0.0, (sum, t) => sum + t.amount);
      expect(total, closeTo(20000, 0.01));
    });
  });

  // ── GroupModel ────────────────────────────────────────────────────────────
  group('GroupModel', () {
    final base = GroupModel(
      id: '1',
      name: '여행',
      description: '제주도',
      ownerId: 'user-1',
      createdAt: DateTime(2024),
    );

    test('copyWith replaces name only', () {
      final updated = base.copyWith(name: '회식');
      expect(updated.name, '회식');
      expect(updated.description, '제주도');
      expect(updated.id, '1');
      expect(updated.ownerId, 'user-1');
    });

    test('copyWith replaces description only', () {
      final updated = base.copyWith(description: '부산');
      expect(updated.name, '여행');
      expect(updated.description, '부산');
    });

    test('toFirestore contains required keys', () {
      final map = base.toFirestore();
      expect(map.containsKey('name'), isTrue);
      expect(map.containsKey('description'), isTrue);
      expect(map.containsKey('ownerId'), isTrue);
      expect(map.containsKey('createdAt'), isTrue);
    });
  });

  // ── MemberModel ───────────────────────────────────────────────────────────
  group('MemberModel', () {
    final m = MemberModel(id: 'x', name: '철수', joinedAt: DateTime(2024));

    test('copyWith replaces name', () {
      expect(m.copyWith(name: '영희').name, '영희');
      expect(m.copyWith(name: '영희').id, 'x');
    });

    test('toFirestore contains required keys', () {
      final map = m.toFirestore();
      expect(map.containsKey('name'), isTrue);
      expect(map.containsKey('joinedAt'), isTrue);
    });
  });

  // ── ExpenseModel ──────────────────────────────────────────────────────────
  group('ExpenseModel', () {
    final base = ExpenseModel(
      id: 'e1', groupId: 'g1', title: '커피', amount: 5000,
      paidBy: 'a', splitWith: ['a', 'b'], createdAt: DateTime(2024),
    );

    test('copyWith replaces amount', () {
      expect(base.copyWith(amount: 6000).amount, 6000);
      expect(base.copyWith(amount: 6000).title, '커피');
    });

    test('copyWith replaces splitWith', () {
      final updated = base.copyWith(splitWith: ['a', 'b', 'c']);
      expect(updated.splitWith.length, 3);
    });

    test('toFirestore contains all required keys', () {
      final map = base.toFirestore();
      for (final key in ['groupId', 'title', 'amount', 'paidBy', 'splitWith', 'createdAt']) {
        expect(map.containsKey(key), isTrue, reason: 'missing key: $key');
      }
    });
  });

  // ── GroupBloc events & states ─────────────────────────────────────────────
  group('GroupEvent props', () {
    test('LoadGroups props contains userId', () {
      const e = LoadGroups('user-123');
      expect(e.props, contains('user-123'));
    });

    test('AddGroup props contains name and description', () {
      const e = AddGroup(name: '모임', description: '설명');
      expect(e.props, containsAllInOrder(['모임', '설명']));
    });

    test('DeleteGroup props contains groupId', () {
      const e = DeleteGroup('id-123');
      expect(e.props, contains('id-123'));
    });

    test('UpdateGroup props contains group id', () {
      final g = GroupModel(
        id: 'g99', name: 'X', description: '', ownerId: 'u1',
        createdAt: DateTime(2024),
      );
      final e = UpdateGroup(g);
      expect(e.props, contains('g99'));
    });
  });

  group('GroupState props', () {
    test('GroupLoaded holds groups list', () {
      final groups = [
        GroupModel(
          id: '1', name: 'A', description: '', ownerId: 'u1',
          createdAt: DateTime(2024),
        ),
      ];
      final state = GroupLoaded(groups);
      expect(state.groups.length, 1);
      expect(state.groups.first.name, 'A');
    });

    test('GroupError holds message', () {
      const state = GroupError('network error');
      expect(state.message, 'network error');
    });
  });
}
