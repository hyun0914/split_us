import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

/// 네트워크 오프라인 상태일 때 화면 상단에 배너를 표시하는 래퍼 위젯.
/// MaterialApp.router의 builder에서 모든 페이지 위에 삽입.
class OfflineBanner extends StatelessWidget {
  final Widget child;
  const OfflineBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ConnectivityResult>>(
      stream: Connectivity().onConnectivityChanged,
      builder: (context, snapshot) {
        final isOffline = snapshot.hasData &&
            snapshot.data!.every((r) => r == ConnectivityResult.none);

        return Column(
          children: [
            if (isOffline)
              Material(
                child: Container(
                  width: double.infinity,
                  color: Colors.orange.shade800,
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 16,
                  ),
                  child: const SafeArea(
                    bottom: false,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.wifi_off, size: 15, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          '오프라인 상태 · 저장된 데이터를 표시 중',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(child: child),
          ],
        );
      },
    );
  }
}
