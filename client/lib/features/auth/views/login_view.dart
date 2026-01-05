import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../providers/auth_provider.dart';
import '../../home/views/home_view.dart';

class LoginView extends ConsumerWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final phoneController = TextEditingController(text: '13800138000');
    final codeController = TextEditingController(text: '123456');

    if (authState == AuthState.authenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const HomeView()),
        );
      });
    }

    return Scaffold(
      body: AdaptiveLayout(
        mobile: _buildMobileLogin(context, ref, authState, phoneController, codeController),
        desktop: _buildDesktopLogin(context, ref, authState, phoneController, codeController),
      ),
    );
  }

  Widget _buildMobileLogin(
    BuildContext context,
    WidgetRef ref,
    AuthState authState,
    TextEditingController phoneController,
    TextEditingController codeController,
  ) {
    return Center(
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(24.0),
          width: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLogo(),
              const SizedBox(height: 48),
              _buildLoginForm(
                context,
                ref,
                authState,
                phoneController,
                codeController,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopLogin(
    BuildContext context,
    WidgetRef ref,
    AuthState authState,
    TextEditingController phoneController,
    TextEditingController codeController,
  ) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryBlue, Color(0xFF64B5F6)],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 400,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppTheme.backgroundGray,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildLogo(),
                const SizedBox(height: 32),
                _buildLoginForm(
                  context,
                  ref,
                  authState,
                  phoneController,
                  codeController,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.style,
            color: Colors.white,
            size: 40,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'GUPAI',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryBlue,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '斗地主',
          style: TextStyle(
            fontSize: 16,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm(
    BuildContext context,
    WidgetRef ref,
    AuthState authState,
    TextEditingController phoneController,
    TextEditingController codeController,
  ) {
    return Column(
      children: [
        TextField(
          controller: phoneController,
          decoration: const InputDecoration(
            hintText: '请输入手机号',
            prefixIcon: Icon(Icons.phone_android, color: AppTheme.textSecondary),
          ),
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: codeController,
          decoration: const InputDecoration(
            hintText: '请输入验证码',
            prefixIcon: Icon(Icons.lock_outline, color: AppTheme.textSecondary),
            suffixIcon: TextButton(
              onPressed: null,
              child: Text('获取验证码'),
            ),
          ),
          obscureText: true,
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: authState == AuthState.loading
              ? null
              : () async {
                  await ref.read(authStateProvider.notifier).mockLogin(
                        phoneController.text,
                        codeController.text,
                      );
                },
          child: authState == AuthState.loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('登录 / 注册'),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: authState == AuthState.loading
              ? null
              : () async {
                  await ref.read(authStateProvider.notifier).mockGuestLogin();
                },
          child: const Text(
            '游客登录',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
        const SizedBox(height: 16),
        if (authState == AuthState.error)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '登录失败，请检查输入',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '💡 Mock 测试',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '手机号: 13800138000\n验证码: 任意6位数字',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
