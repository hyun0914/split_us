import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/core/services/test_data_service.dart';
import 'package:split_us/data/repositories/auth_repository.dart';
import 'package:split_us/presentation/blocs/auth/auth_bloc.dart';
import 'package:split_us/presentation/blocs/auth/auth_state.dart';
import 'package:split_us/presentation/blocs/group/group_state.dart';
import 'package:split_us/presentation/blocs/group/group_bloc.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final _service = TestDataService();
  bool _isLoading = false;
  String? _lastMessage;

  Future<void> _run(Future<void> Function() action, String successMsg) async {
    setState(() {
      _isLoading = true;
      _lastMessage = null;
    });
    try {
      await action();
      setState(() => _lastMessage = '✅ $successMsg');
    } catch (e) {
      setState(() => _lastMessage = '❌ 오류: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('개발자 도구'),
        backgroundColor: cs.surfaceContainerLow,
      ),
      backgroundColor: cs.surfaceContainerLowest,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // 상태 메시지
                if (_lastMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _lastMessage!.startsWith('✅')
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _lastMessage!.startsWith('✅')
                            ? Colors.green.shade200
                            : Colors.red.shade200,
                      ),
                    ),
                    child: Text(
                      _lastMessage!,
                      style: TextStyle(
                        color: _lastMessage!.startsWith('✅')
                            ? Colors.green.shade800
                            : Colors.red.shade800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── 현재 유저 ──────────────────────────────────────────────
                _SectionCard(
                  title: '현재 유저',
                  icon: Icons.person_outline,
                  child: BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, state) {
                      if (state is! AuthAuthenticated) {
                        return const Text('로그인 정보 없음');
                      }
                      final user = state.user;
                      final isAnon = user.isAnonymous;
                      final remaining = context
                          .read<AuthRepository>()
                          .anonymousSessionRemaining;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(
                            label: '유형',
                            value: isAnon ? '익명 (개발자)' : 'Google',
                          ),
                          if (!isAnon) ...[
                            _InfoRow(label: '이름', value: user.displayName ?? '-'),
                            _InfoRow(label: '이메일', value: user.email ?? '-'),
                          ],
                          _InfoRow(
                            label: 'UID',
                            value: user.uid,
                            monospace: true,
                            copyable: true,
                          ),
                          if (isAnon && remaining != null) ...[
                            const SizedBox(height: 8),
                            _AnonymousSessionTimer(remaining: remaining),
                          ],
                        ],
                      );
                    },
                  ),
                ),

                // ── 현재 상태 ──────────────────────────────────────────────
                _SectionCard(
                  title: '현재 앱 상태',
                  icon: Icons.info_outline,
                  child: BlocBuilder<GroupBloc, GroupState>(
                    builder: (context, state) {
                      if (state is GroupLoaded) {
                        return _InfoRow(
                          label: '그룹 수',
                          value: '${state.groups.length}개',
                        );
                      }
                      if (state is GroupLoading) {
                        return const Text('로딩 중...');
                      }
                      return const Text('그룹 없음');
                    },
                  ),
                ),

                // ── 테스트 시나리오 ────────────────────────────────────────
                _SectionCard(
                  title: '테스트 시나리오 생성',
                  icon: Icons.add_circle_outline,
                  child: Column(
                    children: [
                      _ScenarioTile(
                        title: '제주도 여행',
                        subtitle: '4명 · 지출 8건 · 복잡한 정산',
                        icon: Icons.flight_takeoff_outlined,
                        color: Colors.blue,
                        onTap: () => _run(
                          _service.createJejuScenario,
                          '제주도 여행 시나리오 생성 완료',
                        ),
                      ),
                      const Divider(height: 1),
                      _ScenarioTile(
                        title: '팀 회식',
                        subtitle: '3명 · 지출 3건 · 단순 정산',
                        icon: Icons.restaurant_outlined,
                        color: Colors.orange,
                        onTap: () => _run(
                          _service.createHoesikScenario,
                          '팀 회식 시나리오 생성 완료',
                        ),
                      ),
                      const Divider(height: 1),
                      _ScenarioTile(
                        title: '간단 테스트',
                        subtitle: '2명 · 지출 1건 · 최소 구성',
                        icon: Icons.bolt_outlined,
                        color: Colors.green,
                        onTap: () => _run(
                          _service.createSimpleScenario,
                          '간단 테스트 시나리오 생성 완료',
                        ),
                      ),
                    ],
                  ),
                ),

                // ── 데이터 관리 ────────────────────────────────────────────
                _SectionCard(
                  title: '데이터 관리',
                  icon: Icons.storage_outlined,
                  child: Column(
                    children: [
                      _DangerTile(
                        title: '내 모든 데이터 삭제',
                        subtitle: '현재 계정의 그룹·멤버·지출 전부 삭제',
                        onTap: () => _confirmDelete(context),
                      ),
                      const Divider(height: 24),
                      _DangerTile(
                        title: '레거시 데이터 삭제',
                        subtitle: 'ownerId 없는 구버전 데이터 정리\n(인증 도입 이전에 생성된 그룹)',
                        onTap: () => _confirmDeleteLegacy(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  void _confirmDeleteLegacy(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('레거시 데이터 삭제'),
        content: const Text(
          'ownerId가 없는 구버전 그룹 데이터를 삭제합니다.\n'
          '인증 도입 이전에 생성된 그룹이 대상입니다.',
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
            onPressed: () async {
              Navigator.of(context).pop();
              setState(() {
                _isLoading = true;
                _lastMessage = null;
              });
              try {
                final count = await _service.deleteLegacyData();
                setState(() =>
                    _lastMessage = '✅ 레거시 그룹 $count개 삭제 완료');
              } catch (e) {
                setState(() => _lastMessage = '❌ 오류: $e');
              } finally {
                setState(() => _isLoading = false);
              }
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('모든 데이터 삭제'),
        content: const Text(
          '현재 계정의 그룹, 멤버, 지출이 모두 삭제됩니다.\n되돌릴 수 없습니다.',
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
            onPressed: () async {
              Navigator.of(context).pop();
              setState(() {
                _isLoading = true;
                _lastMessage = null;
              });
              try {
                final count = await _service.deleteAllMyData();
                setState(() => _lastMessage = '✅ 그룹 $count개 및 관련 데이터 삭제 완료');
              } catch (e) {
                setState(() => _lastMessage = '❌ 오류: $e');
              } finally {
                setState(() => _isLoading = false);
              }
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }
}

// ─── 하위 위젯들 ──────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: cs.primary, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool monospace;
  final bool copyable;

  const _InfoRow({
    required this.label,
    required this.value,
    this.monospace = false,
    this.copyable = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: monospace ? 'monospace' : null,
                fontSize: 13,
              ),
            ),
          ),
          if (copyable)
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('복사됨'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              child: Icon(
                Icons.copy_outlined,
                size: 14,
                color: cs.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _ScenarioTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ScenarioTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          )),
      trailing: FilledButton.tonal(
        onPressed: onTap,
        child: const Text('생성'),
      ),
    );
  }
}

class _AnonymousSessionTimer extends StatelessWidget {
  final Duration remaining;
  const _AnonymousSessionTimer({required this.remaining});

  @override
  Widget build(BuildContext context) {
    final h = remaining.inHours;
    final m = remaining.inMinutes % 60;
    final isLow = remaining.inHours < 2;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isLow ? Colors.orange.shade50 : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isLow ? Colors.orange.shade200 : Colors.blue.shade200,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 14,
            color: isLow ? Colors.orange.shade700 : Colors.blue.shade700,
          ),
          const SizedBox(width: 6),
          Text(
            '세션 만료까지 $h시간 $m분',
            style: TextStyle(
              fontSize: 12,
              color: isLow ? Colors.orange.shade800 : Colors.blue.shade800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DangerTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DangerTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: cs.errorContainer,
        child: Icon(Icons.delete_forever_outlined, color: cs.error, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w600, color: cs.error),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
      ),
      trailing: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.error,
          side: BorderSide(color: cs.error),
        ),
        onPressed: onTap,
        child: const Text('삭제'),
      ),
    );
  }
}
