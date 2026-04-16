import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/presentation/blocs/auth/auth_bloc.dart';
import 'package:split_us/presentation/blocs/auth/auth_event.dart';
import 'package:split_us/presentation/blocs/auth/auth_state.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: cs.error,
                duration: const Duration(seconds: 6),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                elevation: 0,
                color: cs.surfaceContainerLow,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: 56,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 앱 로고
                        Icon(Icons.splitscreen, size: 72, color: cs.primary),
                        const SizedBox(height: 16),
                        Text(
                          'SplitUs',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '함께 쓰고, 쉽게 정산하세요',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 48),

                        // Google 로그인 버튼
                        BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, state) {
                            final isLoading = state is AuthLoading;
                            return Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: isLoading
                                        ? null
                                        : () => context.read<AuthBloc>().add(
                                              const AuthGoogleSignInRequested(),
                                            ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      side: BorderSide(color: cs.outline),
                                    ),
                                    child: isLoading
                                        ? SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: cs.primary,
                                            ),
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              _GoogleLogo(),
                                              const SizedBox(width: 12),
                                              const Text('Google로 시작하기'),
                                            ],
                                          ),
                                  ),
                                ),

                                // ── 개발자 전용 (debug 빌드에서만 표시) ──
                                if (kDebugMode) ...[
                                  const SizedBox(height: 16),
                                  const Row(
                                    children: [
                                      Expanded(child: Divider()),
                                      Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 8),
                                        child: Text(
                                          'DEV ONLY',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.orange,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Expanded(child: Divider()),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: isLoading
                                          ? null
                                          : () => context
                                              .read<AuthBloc>()
                                              .add(const AuthGuestSignInRequested()),
                                      icon: const Icon(
                                        Icons.developer_mode,
                                        size: 18,
                                        color: Colors.orange,
                                      ),
                                      label: const Text(
                                        '개발자로 바로 진입',
                                        style: TextStyle(color: Colors.orange),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        side: const BorderSide(
                                          color: Colors.orange,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Firebase Anonymous Auth 사용\nrelease 빌드에서는 표시되지 않음',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Google 브랜드 G 아이콘 (간략 버전)
class _GoogleLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    final radius = s / 2;
    final strokeW = s * 0.2;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.butt;

    // 파란색 호 (오른쪽 위 ~ 왼쪽 아래)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeW / 2),
      -0.52, // -30도
      1.57,  // 90도
      false,
      paint,
    );

    // 빨간색 호
    paint.color = const Color(0xFFDB4437);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeW / 2),
      1.05,
      1.57,
      false,
      paint,
    );

    // 노란색 호
    paint.color = const Color(0xFFF4B400);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeW / 2),
      2.62,
      1.05,
      false,
      paint,
    );

    // 초록색 호
    paint.color = const Color(0xFF0F9D58);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeW / 2),
      3.67,
      1.14,
      false,
      paint,
    );

    // 오른쪽 수평 바 (파란색)
    paint
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill
      ..strokeWidth = 0;
    canvas.drawRect(
      Rect.fromLTWH(s * 0.5, s * 0.38, s * 0.5, s * 0.24),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
