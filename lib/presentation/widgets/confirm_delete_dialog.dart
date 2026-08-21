import 'package:flutter/material.dart';

/// 공용 삭제 확인 다이얼로그.
///
/// "삭제"를 누르면 [onConfirm]을 먼저 호출한 뒤 다이얼로그를 닫는다.
/// [extra]로 경고 안내 박스 등 추가 위젯을 [content] 아래에 붙일 수 있다.
Future<void> showConfirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String content,
  required VoidCallback onConfirm,
  Widget? extra,
}) {
  return showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: extra == null
          ? Text(content)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(content),
                const SizedBox(height: 12),
                extra,
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          onPressed: () {
            onConfirm();
            Navigator.of(dialogContext).pop();
          },
          child: const Text('삭제'),
        ),
      ],
    ),
  );
}
