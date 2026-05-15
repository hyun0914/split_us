import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:split_us/core/utils/settlement_calculator.dart';
import 'package:split_us/data/models/expense_model.dart';
import 'package:split_us/data/models/group_model.dart';
import 'package:split_us/data/models/member_model.dart';
import 'package:split_us/data/models/settlement_model.dart';
import 'package:split_us/data/repositories/expense_repository.dart';
import 'package:split_us/data/repositories/member_repository.dart';
import 'package:split_us/presentation/blocs/expense/expense_bloc.dart';
import 'package:split_us/presentation/blocs/expense/expense_event.dart';
import 'package:split_us/presentation/blocs/expense/expense_state.dart';
import 'package:split_us/presentation/blocs/group/group_bloc.dart';
import 'package:split_us/presentation/blocs/group/group_event.dart';
import 'package:split_us/presentation/blocs/group/group_state.dart';
import 'package:split_us/presentation/blocs/member/member_bloc.dart';
import 'package:split_us/presentation/blocs/member/member_event.dart';
import 'package:split_us/presentation/blocs/member/member_state.dart';
import 'package:split_us/data/models/settlement_record_model.dart';
import 'package:split_us/data/repositories/settlement_repository.dart';
import 'package:split_us/presentation/blocs/settlement/settlement_bloc.dart';
import 'package:split_us/presentation/blocs/settlement/settlement_event.dart';
import 'package:split_us/presentation/blocs/settlement/settlement_state.dart';
import 'package:split_us/presentation/widgets/add_expense_dialog.dart';
import 'package:split_us/presentation/widgets/add_group_dialog.dart';
import 'package:split_us/presentation/widgets/add_member_dialog.dart';

final _currencyFmt = NumberFormat('#,###', 'ko_KR');
String _fmt(double v) => '${_currencyFmt.format(v.round())}원';

// ─── 모바일 딥링크용: groupId → GroupModel 조회 후 GroupDetailPage 렌더 ────────

class GroupDetailRoute extends StatelessWidget {
  final String groupId;
  const GroupDetailRoute({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GroupBloc, GroupState>(
      builder: (context, state) {
        if (state is GroupLoaded) {
          final matches = state.groups.where((g) => g.id == groupId);
          if (matches.isNotEmpty) return GroupDetailPage(group: matches.first);
          // 그룹을 찾을 수 없으면 홈으로
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go('/');
          });
        }
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}

// ─── Mobile: full Scaffold page ──────────────────────────────────────────────

class GroupDetailPage extends StatelessWidget {
  final GroupModel group;
  const GroupDetailPage({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (ctx) => MemberBloc(ctx.read<MemberRepository>())
            ..add(LoadMembers(group.id)),
        ),
        BlocProvider(
          create: (ctx) => ExpenseBloc(ctx.read<ExpenseRepository>())
            ..add(LoadExpenses(group.id)),
        ),
        BlocProvider(
          create: (ctx) => SettlementBloc(ctx.read<SettlementRepository>())
            ..add(LoadSettlementRecords(group.id)),
        ),
      ],
      child: _GroupDetailScaffold(group: group),
    );
  }
}

class _GroupDetailScaffold extends StatelessWidget {
  final GroupModel group;
  const _GroupDetailScaffold({required this.group});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(group.name),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: '그룹 수정',
              onPressed: () => showDialog(
                context: context,
                builder: (_) => BlocProvider.value(
                  value: context.read<GroupBloc>(),
                  child: AddGroupDialog(initial: group),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '그룹 삭제',
              onPressed: () => _confirmDelete(context),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.people_outline), text: '멤버'),
              Tab(icon: Icon(Icons.receipt_long_outlined), text: '지출'),
              Tab(icon: Icon(Icons.calculate_outlined), text: '정산'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            MembersTab(group: group),
            ExpensesTab(group: group),
            SettlementTab(groupName: group.name, groupId: group.id),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('그룹 삭제'),
        content: Text('"${group.name}" 그룹을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              context.read<GroupBloc>().add(DeleteGroup(group.id));
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }
}

// ─── Web: embedded panel (no Scaffold) ───────────────────────────────────────

class GroupDetailContent extends StatelessWidget {
  final GroupModel group;
  const GroupDetailContent({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (c) => MemberBloc(c.read<MemberRepository>())
            ..add(LoadMembers(group.id)),
        ),
        BlocProvider(
          create: (c) => ExpenseBloc(c.read<ExpenseRepository>())
            ..add(LoadExpenses(group.id)),
        ),
        BlocProvider(
          create: (c) => SettlementBloc(c.read<SettlementRepository>())
            ..add(LoadSettlementRecords(group.id)),
        ),
      ],
      child: _GroupDetailPanelBody(group: group),
    );
  }
}

// Parent (home_page.dart) wraps this in SizedBox(height: h) so the
// Column + Expanded receives bounded constraints.
class _GroupDetailPanelBody extends StatelessWidget {
  final GroupModel group;
  const _GroupDetailPanelBody({required this.group});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Panel header ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(group.name,
                          style: Theme.of(context).textTheme.headlineSmall),
                      if (group.description.isNotEmpty)
                        Text(
                          group.description,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: cs.onSurfaceVariant),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: '그룹 수정',
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => BlocProvider.value(
                      value: context.read<GroupBloc>(),
                      child: AddGroupDialog(initial: group),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: '그룹 삭제',
                  onPressed: () => _confirmDeletePanel(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const TabBar(
            tabs: [
              Tab(text: '멤버'),
              Tab(text: '지출'),
              Tab(text: '정산'),
            ],
          ),
          const Divider(height: 1),
          // ── Tab content fills remaining height ────────────────────────
          Expanded(
            child: TabBarView(
              children: [
                MembersTab(group: group),
                ExpensesTab(group: group),
                SettlementTab(groupName: group.name, groupId: group.id),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeletePanel(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('그룹 삭제'),
        content: Text('"${group.name}" 그룹을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              context.read<GroupBloc>().add(DeleteGroup(group.id));
              Navigator.of(context).pop();
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }
}

// ─── Members Tab ─────────────────────────────────────────────────────────────

class MembersTab extends StatelessWidget {
  final GroupModel group;
  const MembersTab({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MemberBloc, MemberState>(
      // CRUD 실패(Loaded → Error)만 스낵바로 표시 (로드 에러는 UI에서 처리)
      listenWhen: (prev, curr) => prev is MemberLoaded && curr is MemberError,
      listener: (context, state) {
        if (state is MemberError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('오류: ${state.message}'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      },
      builder: (context, state) {
        final count = state is MemberLoaded ? state.members.length : 0;
        return Column(
          children: [
            _TabActionBar(
              title: '멤버 $count명',
              onAdd: () => showDialog(
                context: context,
                builder: (_) => BlocProvider.value(
                  value: context.read<MemberBloc>(),
                  child: AddMemberDialog(groupId: group.id),
                ),
              ),
            ),
            Expanded(child: _buildBody(context, state)),
          ],
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, MemberState state) {
    if (state is MemberLoading || state is MemberInitial) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is MemberError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 8),
            const Text('데이터를 불러오지 못했습니다', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () =>
                  context.read<MemberBloc>().add(LoadMembers(group.id)),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }
    if (state is MemberLoaded) {
      if (state.members.isEmpty) {
        return const _EmptyHint(
          icon: Icons.people_outline,
          message: '멤버가 없습니다.\n추가 버튼으로 멤버를 추가하세요.',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.members.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (ctx, i) =>
            _MemberCard(group: group, member: state.members[i]),
      );
    }
    return const SizedBox();
  }
}

class _MemberCard extends StatelessWidget {
  final GroupModel group;
  final MemberModel member;
  const _MemberCard({required this.group, required this.member});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: cs.primaryContainer,
          child: Text(
            member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
            style: TextStyle(
              color: cs.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(member.name),
        subtitle: Text(
          '${DateFormat('yyyy.MM.dd').format(member.joinedAt)} 참여',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => showDialog(
                context: context,
                builder: (_) => BlocProvider.value(
                  value: context.read<MemberBloc>(),
                  child: AddMemberDialog(groupId: group.id, initial: member),
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline,
                  size: 20, color: cs.error),
              onPressed: () => _confirmDelete(context),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('멤버 삭제'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('"${member.name}"을 삭제할까요?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '이 멤버가 결제한 지출은 함께 삭제됩니다.\n분담에만 포함된 지출은 해당 멤버가 제외됩니다.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              context.read<MemberBloc>().add(
                    DeleteMember(groupId: group.id, memberId: member.id),
                  );
              Navigator.of(context).pop();
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }
}

// ─── Expenses Tab ─────────────────────────────────────────────────────────────

class ExpensesTab extends StatelessWidget {
  final GroupModel group;
  const ExpensesTab({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return BlocListener<ExpenseBloc, ExpenseState>(
      // CRUD 실패(Loaded → Error)만 스낵바로 표시
      listenWhen: (prev, curr) => prev is ExpenseLoaded && curr is ExpenseError,
      listener: (context, state) {
        if (state is ExpenseError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('오류: ${state.message}'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      },
      child: BlocBuilder<MemberBloc, MemberState>(
        builder: (context, memberState) {
          final members = memberState is MemberLoaded
              ? memberState.members
              : <MemberModel>[];
          return BlocBuilder<ExpenseBloc, ExpenseState>(
            builder: (context, expenseState) {
              final count = expenseState is ExpenseLoaded
                  ? expenseState.expenses.length
                  : 0;
              return Column(
                children: [
                  _TabActionBar(
                    title: '지출 $count건',
                    onAdd: members.isEmpty
                        ? null
                        : () => showDialog(
                              context: context,
                              builder: (_) => BlocProvider.value(
                                value: context.read<ExpenseBloc>(),
                                child: AddExpenseDialog(
                                  groupId: group.id,
                                  members: members,
                                ),
                              ),
                            ),
                    addTooltip:
                        members.isEmpty ? '멤버를 먼저 추가해주세요' : '지출 추가',
                  ),
                  Expanded(
                      child: _buildBody(context, expenseState, members)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ExpenseState state,
    List<MemberModel> members,
  ) {
    if (state is ExpenseLoading || state is ExpenseInitial) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is ExpenseError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 8),
            const Text('데이터를 불러오지 못했습니다', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () =>
                  context.read<ExpenseBloc>().add(LoadExpenses(group.id)),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }
    if (state is ExpenseLoaded) {
      if (state.expenses.isEmpty) {
        return const _EmptyHint(
          icon: Icons.receipt_long_outlined,
          message: '지출이 없습니다.\n추가 버튼으로 지출을 기록하세요.',
        );
      }
      final memberMap = {for (final m in members) m.id: m.name};
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.expenses.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (ctx, i) => _ExpenseCard(
          group: group,
          expense: state.expenses[i],
          members: members,
          memberMap: memberMap,
        ),
      );
    }
    return const SizedBox();
  }
}

class _ExpenseCard extends StatelessWidget {
  final GroupModel group;
  final ExpenseModel expense;
  final List<MemberModel> members;
  final Map<String, String> memberMap;

  const _ExpenseCard({
    required this.group,
    required this.expense,
    required this.members,
    required this.memberMap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final paidByName = memberMap[expense.paidBy] ?? expense.paidBy;
    final isCustomSplit =
        expense.splitAmounts != null && expense.splitAmounts!.isNotEmpty;

    final String splitDetail;
    if (isCustomSplit) {
      splitDetail = '직접 분할 · ${expense.splitAmounts!.length}명';
    } else {
      final perPerson = expense.splitWith.isNotEmpty
          ? expense.amount / expense.splitWith.length
          : expense.amount;
      splitDetail = '1인당 ${_fmt(perPerson)}';
    }

    final splitNames = isCustomSplit
        ? expense.splitAmounts!.keys
            .map((id) => memberMap[id] ?? id)
            .join(', ')
        : expense.splitWith.map((id) => memberMap[id] ?? id).join(', ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(expense.title,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    '$paidByName 결제 · $splitDetail',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  Text(
                    '분담: $splitNames',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              _fmt(expense.amount),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') {
                  showDialog(
                    context: context,
                    builder: (_) => BlocProvider.value(
                      value: context.read<ExpenseBloc>(),
                      child: AddExpenseDialog(
                        groupId: group.id,
                        members: members,
                        initial: expense,
                      ),
                    ),
                  );
                } else if (v == 'delete') {
                  _confirmDelete(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('수정')),
                PopupMenuItem(value: 'delete', child: Text('삭제')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('지출 삭제'),
        content: Text('"${expense.title}" 지출을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              context.read<ExpenseBloc>().add(
                    DeleteExpense(
                        groupId: expense.groupId, expenseId: expense.id),
                  );
              Navigator.of(context).pop();
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }
}

// ─── Settlement Tab ───────────────────────────────────────────────────────────

class SettlementTab extends StatelessWidget {
  final String groupName;
  final String groupId;
  const SettlementTab(
      {super.key, required this.groupName, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MemberBloc, MemberState>(
      builder: (context, memberState) {
        return BlocBuilder<ExpenseBloc, ExpenseState>(
          builder: (context, expenseState) {
            return BlocBuilder<SettlementBloc, SettlementState>(
              builder: (context, settlementState) {
                if (memberState is MemberError) {
                  return Center(
                      child: Text('멤버 로딩 오류: ${memberState.message}'));
                }
                if (expenseState is ExpenseError) {
                  return Center(
                      child: Text('지출 로딩 오류: ${expenseState.message}'));
                }
                if (memberState is! MemberLoaded ||
                    expenseState is! ExpenseLoaded) {
                  return const Center(child: CircularProgressIndicator());
                }
                final summary = SettlementCalculator.calculate(
                  memberState.members,
                  expenseState.expenses,
                );
                final records = settlementState is SettlementLoaded
                    ? settlementState.records
                    : <SettlementRecordModel>[];
                return _SettlementView(
                  members: memberState.members,
                  summary: summary,
                  groupName: groupName,
                  groupId: groupId,
                  records: records,
                );
              },
            );
          },
        );
      },
    );
  }
}

class _SettlementView extends StatelessWidget {
  final List<MemberModel> members;
  final SettlementSummary summary;
  final String groupName;
  final String groupId;
  final List<SettlementRecordModel> records;

  const _SettlementView({
    required this.members,
    required this.summary,
    required this.groupName,
    required this.groupId,
    required this.records,
  });

  SettlementRecordModel? _findRecord(SettlementTransaction tx) {
    for (final r in records) {
      if (r.fromId == tx.fromId &&
          r.toId == tx.toId &&
          (r.amount - tx.amount).abs() <= 1.0) {
        return r;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (members.isEmpty) {
      return const _EmptyHint(
        icon: Icons.calculate_outlined,
        message: '멤버를 추가하면 정산 결과를 확인할 수 있습니다.',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary card
        Card(
          color: cs.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _SummaryRow(
                  label: '총 지출',
                  value: _fmt(summary.totalExpenses),
                  bold: true,
                ),
                const SizedBox(height: 8),
                _SummaryRow(
                  label: '1인당 평균 부담',
                  value: _fmt(summary.perPersonShare),
                ),
                if (summary.totalExpenses > 0) ...[
                  const SizedBox(height: 12),
                  Divider(
                      color: cs.onPrimaryContainer.withValues(alpha: 0.2)),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.copy_outlined, size: 16),
                      label: const Text('정산 결과 복사'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.onPrimaryContainer,
                        side: BorderSide(
                          color: cs.onPrimaryContainer.withValues(alpha: 0.4),
                        ),
                      ),
                      onPressed: () => _copyToClipboard(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('멤버별 현황',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...members.map((m) {
          final balance = summary.balances[m.id] ?? 0.0;
          final isPositive = balance > 0.01;
          final isNegative = balance < -0.01;
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: cs.primaryContainer,
                child: Text(
                  m.name.isNotEmpty ? m.name[0].toUpperCase() : '?',
                  style: TextStyle(color: cs.onPrimaryContainer),
                ),
              ),
              title: Text(m.name),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    isPositive
                        ? '+${_fmt(balance)}'
                        : isNegative
                            ? '-${_fmt(-balance)}'
                            : '정산 완료',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isPositive
                          ? Colors.green.shade700
                          : isNegative
                              ? cs.error
                              : cs.onSurface,
                    ),
                  ),
                  if (isPositive || isNegative)
                    Text(
                      isPositive ? '받을 금액' : '줄 금액',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          );
        }),
        if (summary.transactions.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('정산 방법',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...summary.transactions.map((t) {
            final record = _findRecord(t);
            final isDone = record != null;
            return Card(
              color: isDone ? Colors.green.shade50 : null,
              child: ListTile(
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: isDone
                      ? Colors.green.shade100
                      : cs.errorContainer,
                  child: Icon(
                    isDone ? Icons.check : Icons.arrow_forward,
                    size: 16,
                    color: isDone ? Colors.green.shade700 : cs.error,
                  ),
                ),
                title: RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isDone ? Colors.green.shade700 : null,
                        ),
                    children: [
                      TextSpan(
                        text: t.fromName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const TextSpan(text: '  →  '),
                      TextSpan(
                        text: t.toName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _fmt(t.amount),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDone ? Colors.green.shade700 : cs.primary,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (isDone)
                      IconButton(
                        icon: const Icon(Icons.undo, size: 18),
                        tooltip: '완료 취소',
                        onPressed: () =>
                            context.read<SettlementBloc>().add(
                                  UndoTransaction(
                                    groupId: groupId,
                                    recordId: record.id,
                                  ),
                                ),
                      )
                    else
                      IconButton(
                        icon: Icon(Icons.check_circle_outline,
                            size: 20, color: Colors.green.shade600),
                        tooltip: '완료',
                        onPressed: () =>
                            context.read<SettlementBloc>().add(
                                  CompleteTransaction(
                                    groupId: groupId,
                                    fromId: t.fromId,
                                    toId: t.toId,
                                    amount: t.amount,
                                  ),
                                ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
        if (summary.transactions.isEmpty && summary.totalExpenses > 0)
          Card(
            color: Colors.green.shade50,
            child: ListTile(
              leading:
                  Icon(Icons.check_circle, color: Colors.green.shade700),
              title: const Text('모든 정산이 완료되었습니다!'),
            ),
          ),
        if (summary.totalExpenses == 0)
          const _EmptyHint(
            icon: Icons.receipt_long_outlined,
            message: '지출을 추가하면 정산 결과가 표시됩니다.',
          ),
      ],
    );
  }
}

extension on _SettlementView {
  String _buildCopyText() {
    final buf = StringBuffer();
    buf.writeln('[SplitUs 정산 결과] $groupName');
    buf.writeln();
    buf.writeln('총 지출: ${_fmt(summary.totalExpenses)}');
    buf.writeln('1인당 평균: ${_fmt(summary.perPersonShare)}');
    if (summary.transactions.isNotEmpty) {
      buf.writeln();
      buf.writeln('[정산 방법]');
      for (final t in summary.transactions) {
        buf.writeln('${t.fromName} → ${t.toName}: ${_fmt(t.amount)}');
      }
    } else {
      buf.writeln();
      buf.writeln('모든 정산이 완료되었습니다!');
    }
    return buf.toString().trimRight();
  }

  void _copyToClipboard(BuildContext context) {
    Clipboard.setData(ClipboardData(text: _buildCopyText()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('정산 결과가 클립보드에 복사되었습니다'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryRow(
      {required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(color: cs.onPrimaryContainer, fontSize: 14)),
        Text(
          value,
          style: TextStyle(
            color: cs.onPrimaryContainer,
            fontWeight: bold ? FontWeight.bold : FontWeight.w500,
            fontSize: bold ? 20 : 14,
          ),
        ),
      ],
    );
  }
}

// ─── Shared small widgets ─────────────────────────────────────────────────────

class _TabActionBar extends StatelessWidget {
  final String title;
  final VoidCallback? onAdd;
  final String? addTooltip;
  const _TabActionBar({required this.title, this.onAdd, this.addTooltip});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Row(
        children: [
          Text(title,
              style: Theme.of(context).textTheme.titleSmall),
          const Spacer(),
          Tooltip(
            message: addTooltip ?? '추가',
            child: FilledButton.tonalIcon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('추가'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyHint({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 64,
              color: Theme.of(context).colorScheme.outlineVariant),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
