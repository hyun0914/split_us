import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/data/models/expense_model.dart';
import 'package:split_us/data/models/member_model.dart';
import 'package:split_us/presentation/blocs/expense/expense_bloc.dart';
import 'package:split_us/presentation/blocs/expense/expense_event.dart';

class AddExpenseDialog extends StatefulWidget {
  final String groupId;
  final List<MemberModel> members;
  final ExpenseModel? initial;

  const AddExpenseDialog({
    super.key,
    required this.groupId,
    required this.members,
    this.initial,
  });

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late String _paidBy;
  late Set<String> _splitWith;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initial?.title ?? '');
    _amountCtrl = TextEditingController(
      text: widget.initial != null
          ? widget.initial!.amount.toStringAsFixed(0)
          : '',
    );
    _paidBy = widget.initial?.paidBy ??
        (widget.members.isNotEmpty ? widget.members.first.id : '');
    _splitWith = widget.initial != null
        ? Set<String>.from(widget.initial!.splitWith)
        : Set<String>.from(widget.members.map((m) => m.id));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_splitWith.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('분담할 멤버를 1명 이상 선택해주세요')),
      );
      return;
    }

    final expense = ExpenseModel(
      id: widget.initial?.id ?? '',
      groupId: widget.groupId,
      title: _titleCtrl.text.trim(),
      amount: double.parse(_amountCtrl.text.replaceAll(',', '')),
      paidBy: _paidBy,
      splitWith: _splitWith.toList(),
      createdAt: widget.initial?.createdAt ?? DateTime.now(),
    );

    final bloc = context.read<ExpenseBloc>();
    if (widget.initial == null) {
      bloc.add(AddExpense(expense));
    } else {
      bloc.add(UpdateExpense(expense));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? '지출 수정' : '지출 추가'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: '항목명 *'),
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '항목명을 입력해주세요' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountCtrl,
                  decoration: const InputDecoration(
                    labelText: '금액 *',
                    suffixText: '원',
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  validator: (v) {
                    if (v == null || v.isEmpty) return '금액을 입력해주세요';
                    final n = double.tryParse(v);
                    if (n == null || n <= 0) return '올바른 금액을 입력해주세요';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  '결제자',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _paidBy.isNotEmpty ? _paidBy : null,
                  decoration: const InputDecoration(labelText: '누가 결제했나요? *'),
                  items: widget.members
                      .map((m) => DropdownMenuItem(
                            value: m.id,
                            child: Text(m.name),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _paidBy = v ?? ''),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? '결제자를 선택해주세요' : null,
                ),
                const SizedBox(height: 16),
                Text(
                  '분담 멤버',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                ...widget.members.map((m) => CheckboxListTile(
                      dense: true,
                      title: Text(m.name),
                      value: _splitWith.contains(m.id),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _splitWith.add(m.id);
                          } else {
                            _splitWith.remove(m.id);
                          }
                        });
                      },
                    )),
              ],
            ),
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
