import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/core/utils/responsive.dart';
import 'package:split_us/data/models/group_model.dart';
import 'package:split_us/presentation/blocs/group/group_bloc.dart';
import 'package:split_us/presentation/blocs/group/group_state.dart';
import 'package:split_us/presentation/pages/group_detail_page.dart';
import 'package:split_us/presentation/widgets/add_group_dialog.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  GroupModel? _selectedGroup;

  @override
  Widget build(BuildContext context) {
    final isWeb = Responsive.isWeb(context);

    // Listen for group deletions to clear selected group
    return BlocListener<GroupBloc, GroupState>(
      listener: (context, state) {
        if (_selectedGroup != null && state is GroupLoaded) {
          final stillExists =
              state.groups.any((g) => g.id == _selectedGroup!.id);
          if (!stillExists) {
            setState(() => _selectedGroup = null);
          } else {
            // Update selected group data if it was edited
            final updated =
                state.groups.firstWhere((g) => g.id == _selectedGroup!.id);
            if (updated.name != _selectedGroup!.name ||
                updated.description != _selectedGroup!.description) {
              setState(() => _selectedGroup = updated);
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
              // Sidebar – explicit height so Column+Expanded works
              SizedBox(
                width: 300,
                height: h,
                child: Column(
                  children: [
                    _WebSidebarHeader(),
                    Expanded(
                      child: _GroupListView(
                        selectedGroupId: _selectedGroup?.id,
                        onGroupTap: (group) =>
                            setState(() => _selectedGroup = group),
                      ),
                    ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1, thickness: 1),
              // Main panel – explicit height passes bounded constraints down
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
      ),
      body: _GroupListView(
        onGroupTap: (group) => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<GroupBloc>(),
              child: GroupDetailPage(group: group),
            ),
          ),
        ),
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
        ],
      ),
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
        backgroundColor:
            selected ? cs.primary : cs.primaryContainer,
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
