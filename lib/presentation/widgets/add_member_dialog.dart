import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/data/models/member_model.dart';
import 'package:split_us/presentation/blocs/member/member_bloc.dart';
import 'package:split_us/presentation/blocs/member/member_event.dart';

class AddMemberDialog extends StatefulWidget {
  final String groupId;
  final MemberModel? initial;
  const AddMemberDialog({super.key, required this.groupId, this.initial});

  @override
  State<AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<AddMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initial?.name ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final bloc = context.read<MemberBloc>();
    if (widget.initial == null) {
      bloc.add(AddMember(
        groupId: widget.groupId,
        name: _nameCtrl.text.trim(),
      ));
    } else {
      bloc.add(UpdateMember(
        groupId: widget.groupId,
        member: widget.initial!.copyWith(name: _nameCtrl.text.trim()),
      ));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? '멤버 수정' : '멤버 추가'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 320,
          child: TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: '이름 *'),
            autofocus: true,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? '이름을 입력해주세요' : null,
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
          child: Text(isEdit ? '수정' : '추가'),
        ),
      ],
    );
  }
}
