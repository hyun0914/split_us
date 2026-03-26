import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/data/models/group_model.dart';
import 'package:split_us/presentation/blocs/group/group_bloc.dart';
import 'package:split_us/presentation/blocs/group/group_event.dart';

class AddGroupDialog extends StatefulWidget {
  final GroupModel? initial;
  const AddGroupDialog({super.key, this.initial});

  @override
  State<AddGroupDialog> createState() => _AddGroupDialogState();
}

class _AddGroupDialogState extends State<AddGroupDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initial?.name ?? '');
    _descCtrl =
        TextEditingController(text: widget.initial?.description ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final bloc = context.read<GroupBloc>();
    if (widget.initial == null) {
      bloc.add(AddGroup(
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
      ));
    } else {
      bloc.add(UpdateGroup(widget.initial!.copyWith(
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
      )));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? '그룹 수정' : '새 그룹 만들기'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: '그룹 이름 *'),
                autofocus: true,
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? '그룹 이름을 입력해주세요' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: '설명 (선택)'),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEdit ? '수정' : '만들기'),
        ),
      ],
    );
  }
}
