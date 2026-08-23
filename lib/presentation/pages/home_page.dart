import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:split_us/core/utils/responsive.dart';
import 'package:split_us/data/models/group_model.dart';
import 'package:split_us/presentation/blocs/auth/auth_bloc.dart';
import 'package:split_us/presentation/blocs/auth/auth_event.dart';
import 'package:split_us/presentation/blocs/auth/auth_state.dart';
import 'package:split_us/presentation/blocs/group/group_bloc.dart';
import 'package:split_us/presentation/blocs/group/group_event.dart';
import 'package:split_us/presentation/blocs/group/group_state.dart';
import 'package:split_us/presentation/pages/group_detail_page.dart';
import 'package:split_us/presentation/widgets/add_group_dialog.dart';

class HomePage extends StatefulWidget {
  /// URL에서 넘어온 groupId (딥링크 진입 시 해당 그룹을 자동 선택)
  final String? initialGroupId;

  const HomePage({super.key, this.initialGroupId});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  GroupModel? _selectedGroup;

  // didChangeDependencies에서 한 번만 초기 그룹 탐색
  bool _initialResolved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialResolved && widget.initialGroupId != null) {
      final state = context.read<GroupBloc>().state;
      if (state is GroupLoaded) {
        _resolveInitialGroup(state.groups);
      }
    }
  }

  void _resolveInitialGroup(List<GroupModel> groups) {
    if (_initialResolved || widget.initialGroupId == null) return;
    final matches = groups.where((g) => g.id == widget.initialGroupId);
    if (matches.isNotEmpty) {
      setState(() {
        _selectedGroup = matches.first;
        _initialResolved = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = Responsive.isWeb(context);

    return BlocListener<GroupBloc, GroupState>(
      listener: (context, state) {
        if (state is GroupLoaded) {
          // 딥링크로 진입했으나 첫 프레임에 그룹이 없었던 경우 재시도
          if (!_initialResolved && widget.initialGroupId != null) {
            _resolveInitialGroup(state.groups);
          }

          // 선택된 그룹이 삭제되었으면 패널 닫기
          if (_selectedGroup != null) {
            final stillExists =
                state.groups.any((g) => g.id == _selectedGroup!.id);
            if (!stillExists) {
              setState(() => _selectedGroup = null);
              context.go('/');
            } else {
              // 그룹 이름/설명이 수정된 경우 반영
              final updated =
                  state.groups.firstWhere((g) => g.id == _selectedGroup!.id);
              if (updated.name != _selectedGroup!.name ||
                  updated.description != _selectedGroup!.description) {
                setState(() => _selectedGroup = updated);
              }
            }
          }
        }
      },
      child: isWeb ? _buildWebLayout() : _buildMobileLayout(),
    );
  }

  // ─── Web layout: sidebar + detail panel ────────────────────────────────────
  Widget _buildWebLayout() {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight;
          return Row(
            children: [
              SizedBox(
                width: 300,
                height: h,
                child: Column(
                  children: [
                    _WebSidebarHeader(),
                    Expanded(
                      child: _GroupListView(
                        selectedGroupId: _selectedGroup?.id,
                        onGroupTap: (group) {
                          setState(() => _selectedGroup = group);
                          context.go('/group/${group.id}');
                        },
                      ),
                    ),
                    if (kDebugMode) _AdminFooterLink(),
                  ],
                ),
              ),
              const VerticalDivider(width: 1, thickness: 1),
              Expanded(
                child: SizedBox(
                  height: h,
                  child: _selectedGroup == null
                      ? const _EmptyDetailPanel()
                      : GroupDetailContent(
                          key: ValueKey(_selectedGroup!.id),
                          group: _selectedGroup!,
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ─── Mobile layout: group list + FAB ───────────────────────────────────────
  Widget _buildMobileLayout() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SplitUs'),
        centerTitle: false,
        actions: [
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.developer_mode_outlined),
              tooltip: '개발자 도구',
              onPressed: () => context.push('/admin'),
            ),
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final isGuest = state is AuthAuthenticated &&
                  state.user.isAnonymous;
              if (isGuest) {
                return IconButton(
                  icon: const Icon(Icons.person_add_alt_outlined),
                  tooltip: 'Google 계정 연결',
                  onPressed: () => context.push('/login'),
                );
              }
              return IconButton(
                icon: const Icon(Icons.logout),
                tooltip: '로그아웃',
                onPressed: () => context
                    .read<AuthBloc>()
                    .add(const AuthSignOutRequested()),
              );
            },
          ),
        ],
      ),
      body: _GroupListView(
        onGroupTap: (group) => context.push('/group/${group.id}'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => BlocProvider.value(
            value: context.read<GroupBloc>(),
            child: const AddGroupDialog(),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('새 그룹'),
      ),
    );
  }
}

// ─── Web Sidebar Header ───────────────────────────────────────────────────────

class _WebSidebarHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      color: cs.primaryContainer.withValues(alpha: 0.3),
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
      child: Row(
        children: [
          Icon(Icons.splitscreen, color: cs.primary, size: 28),
          const SizedBox(width: 8),
          Text(
            'SplitUs',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: '새 그룹 만들기',
            onPressed: () => showDialog(
              context: context,
              builder: (_) => BlocProvider.value(
                value: context.read<GroupBloc>(),
                child: const AddGroupDialog(),
              ),
            ),
          ),
          _UserAvatarButton(),
        ],
      ),
    );
  }
}

class _UserAvatarButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final user = state is AuthAuthenticated ? state.user : null;
        final isGuest = user?.isAnonymous ?? false;
        final photoUrl = user?.photoURL;
        final initial = user?.displayName?.isNotEmpty == true
            ? user!.displayName![0].toUpperCase()
            : user?.email?.isNotEmpty == true
                ? user!.email![0].toUpperCase()
                : '?';

        return PopupMenuButton<String>(
          tooltip: '계정 메뉴',
          onSelected: (value) {
            if (value == 'link') {
              context.push('/login');
            } else if (value == 'signout') {
              context.read<AuthBloc>().add(const AuthSignOutRequested());
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isGuest ? '게스트로 사용 중' : (user?.displayName ?? ''),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (user?.email != null)
                    Text(
                      user!.email!,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            if (isGuest)
              const PopupMenuItem(
                value: 'link',
                child: Row(
                  children: [
                    Icon(Icons.person_add_alt_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Google 계정 연결'),
                  ],
                ),
              )
            else
              const PopupMenuItem(
                value: 'signout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18),
                    SizedBox(width: 8),
                    Text('로그아웃'),
                  ],
                ),
              ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: cs.primary,
              foregroundImage:
                  photoUrl != null ? NetworkImage(photoUrl) : null,
              child: Text(
                initial,
                style: TextStyle(
                  color: cs.onPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Group List View ──────────────────────────────────────────────────────────

class _GroupListView extends StatelessWidget {
  final String? selectedGroupId;
  final void Function(GroupModel) onGroupTap;

  const _GroupListView({
    this.selectedGroupId,
    required this.onGroupTap,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GroupBloc, GroupState>(
      builder: (context, state) {
        if (state is GroupLoading || state is GroupInitial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is GroupError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 8),
                Text('오류가 발생했습니다\n${state.message}',
                    textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    final authState = context.read<AuthBloc>().state;
                    if (authState is AuthAuthenticated) {
                      context
                          .read<GroupBloc>()
                          .add(LoadGroups(authState.user.uid));
                    }
                  },
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('다시 시도'),
                ),
              ],
            ),
          );
        }
        if (state is GroupLoaded) {
          if (state.groups.isEmpty) {
            return const _EmptyGroupsHint();
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: state.groups.length,
            itemBuilder: (ctx, i) {
              final group = state.groups[i];
              return _GroupListTile(
                group: group,
                selected: selectedGroupId == group.id,
                onTap: () => onGroupTap(group),
              );
            },
          );
        }
        return const SizedBox();
      },
    );
  }
}

class _GroupListTile extends StatelessWidget {
  final GroupModel group;
  final bool selected;
  final VoidCallback onTap;

  const _GroupListTile({
    required this.group,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      selected: selected,
      selectedTileColor: cs.primaryContainer.withValues(alpha: 0.5),
      selectedColor: cs.primary,
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: selected ? cs.primary : cs.primaryContainer,
        child: Text(
          group.name.isNotEmpty ? group.name[0].toUpperCase() : '?',
          style: TextStyle(
            color: selected ? cs.onPrimary : cs.onPrimaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(
        group.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: group.description.isNotEmpty
          ? Text(
              group.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : null,
    );
  }
}

// ─── Empty states ─────────────────────────────────────────────────────────────

class _EmptyGroupsHint extends StatelessWidget {
  const _EmptyGroupsHint();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.group_add_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          const SizedBox(height: 12),
          Text(
            '그룹이 없습니다.\n새 그룹을 만들어보세요!',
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

class _AdminFooterLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => context.push('/admin'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: Row(
          children: [
            Icon(Icons.developer_mode_outlined,
                size: 16, color: cs.onSurfaceVariant),
            const SizedBox(width: 8),
            Text(
              '개발자 도구',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDetailPanel extends StatelessWidget {
  const _EmptyDetailPanel();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.touch_app_outlined,
            size: 80,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          const SizedBox(height: 16),
          Text(
            '왼쪽에서 그룹을 선택하세요',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
