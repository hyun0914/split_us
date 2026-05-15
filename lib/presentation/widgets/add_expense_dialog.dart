import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:split_us/data/models/expense_model.dart';
import 'package:split_us/data/models/member_model.dart';
import 'package:split_us/presentation/blocs/expense/expense_bloc.dart';
import 'package:split_us/presentation/blocs/expense/expense_event.dart';

enum _SplitMode { equal, custom }

final _currencyFmt = NumberFormat('#,###', 'ko_KR');
String _fmtAmt(double v) => '${_currencyFmt.format(v.round())}원';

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
  late _SplitMode _splitMode;
  late final Map<String, TextEditingController> _customCtrls;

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

    final hasCustom = widget.initial?.splitAmounts?.isNotEmpty == true;
    _splitMode = hasCustom ? _SplitMode.custom : _SplitMode.equal;

    _customCtrls = {
      for (final m in widget.members)
        m.id: TextEditingController(
          text: hasCustom
              ? (widget.initial!.splitAmounts![m.id]?.toStringAsFixed(0) ?? '')
              : '',
        ),
    };

    for (final ctrl in _customCtrls.values) {
      ctrl.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    for (final c in _customCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  double get _customTotal => _customCtrls.values.fold(
        0.0,
        (sum, c) => sum + (double.tryParse(c.text) ?? 0),
      );

  void _fillEqually() {
    final total = double.tryParse(_amountCtrl.text) ?? 0;
    if (total <= 0 || widget.members.isEmpty) return;
    final share = (total / widget.members.length).round();
    setState(() {
      for (final m in widget.members) {
        _customCtrls[m.id]!.text = share.toString();
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final expenseAmount =
        double.parse(_amountCtrl.text.replaceAll(',', ''));

    if (_splitMode == _SplitMode.equal) {
      if (_splitWith.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('분담할 멤버를 1명 이상 선택해주세요')),
        );
        return;
      }
    } else {
      final assigned = _customTotal;
      if ((assigned - expenseAmount).abs() > 0.5) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '배정 금액(${_fmtAmt(assigned)})이 지출 금액(${_fmtAmt(expenseAmount)})과 다릅니다',
            ),
          ),
        );
        return;
      }
      final anyAssigned =
          _customCtrls.values.any((c) => (double.tryParse(c.text) ?? 0) > 0);
      if (!anyAssigned) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('분담할 멤버에게 금액을 입력해주세요')),
        );
        return;
      }
    }

    Map<String, double>? splitAmounts;
    List<String> splitWith;

    if (_splitMode == _SplitMode.custom) {
      splitAmounts = {};
      for (final m in widget.members) {
        final amt = double.tryParse(_customCtrls[m.id]!.text) ?? 0;
        if (amt > 0) splitAmounts[m.id] = amt;
      }
      splitWith = splitAmounts.keys.toList();
    } else {
      splitAmounts = null;
      splitWith = _splitWith.toList();
    }

    final expense = ExpenseModel(
      id: widget.initial?.id ?? '',
      groupId: widget.groupId,
      title: _titleCtrl.text.trim(),
      amount: expenseAmount,
      paidBy: _paidBy,
      splitWith: splitWith,
      splitAmounts: splitAmounts,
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
    final cs = Theme.of(context).colorScheme;
    final expenseTotal = double.tryParse(_amountCtrl.text) ?? 0;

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
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  validator: (v) {
                    if (v == null || v.isEmpty) return '금액을 입력해주세요';
                    final n = double.tryParse(v);
                    if (n == null || n <= 0) return '올바른 금액을 입력해주세요';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Text('결제자', style: Theme.of(context).textTheme.labelLarge),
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
                // ── 분할 방식 토글 ──────────────────────────────────────
                Row(
                  children: [
                    Text('분할 방식',
                        style: Theme.of(context).textTheme.labelLarge),
                    const Spacer(),
                    SegmentedButton<_SplitMode>(
                      segments: const [
                        ButtonSegment(
                          value: _SplitMode.equal,
                          label: Text('균등'),
                        ),
                        ButtonSegment(
                          value: _SplitMode.custom,
                          label: Text('직접 입력'),
                        ),
                      ],
                      selected: {_splitMode},
                      onSelectionChanged: (v) =>
                          setState(() => _splitMode = v.first),
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // ── 균등 분할: 멤버 체크박스 ────────────────────────────
                if (_splitMode == _SplitMode.equal)
                  ...widget.members.map(
                    (m) => CheckboxListTile(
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
                    ),
                  ),
                // ── 직접 입력: 멤버별 금액 필드 ─────────────────────────
                if (_splitMode == _SplitMode.custom) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: _fillEqually,
                        icon: const Icon(Icons.auto_fix_high, size: 16),
                        label: const Text('균등 자동 배분'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                  ...widget.members.map(
                    (m) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(m.name)),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 110,
                            child: TextField(
                              controller: _customCtrls[m.id],
                              decoration: const InputDecoration(
                                suffixText: '원',
                                isDense: true,
                                hintText: '0',
                              ),
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // 합계 표시 행
                  Builder(builder: (context) {
                    final assigned = _customTotal;
                    final diff = expenseTotal - assigned;
                    final isMatch = diff.abs() <= 0.5;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isMatch
                            ? Colors.green.shade50
                            : cs.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '배정 합계',
                            style: TextStyle(
                              fontSize: 13,
                              color: isMatch
                                  ? Colors.green.shade700
                                  : cs.onErrorContainer,
                            ),
                          ),
                          Text(
                            isMatch
                                ? _fmtAmt(assigned)
                                : '${_fmtAmt(assigned)} (나머지 ${_fmtAmt(diff.abs())})',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isMatch
                                  ? Colors.green.shade700
                                  : cs.onErrorContainer,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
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
