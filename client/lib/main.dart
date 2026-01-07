import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/views/login_view.dart';
import 'features/auth/views/register_view.dart';
import 'features/auth/views/change_password_view.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/game_hall/views/game_hall_view.dart';
import 'features/room/views/room_list_view.dart';
import 'features/room/views/create_room_view.dart';
import 'features/room/views/room_search_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]).then((_) {
    runApp(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MyApp(),
      ),
    );
  });
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ScreenUtilInit(
      designSize: const Size(375, 812), // iPhone X design size
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        // 监听认证状态
        final authState = ref.watch(authStateProvider);

        return MaterialApp(
          title: 'Gupai - 斗地主',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          // 根据认证状态显示不同的首页
          home: authState == AuthState.authenticated
              ? const GameHallView()  // 已登录，显示游戏大厅
              : const LoginView(),  // 未登录，显示登录页
          routes: {
            '/register': (context) => const RegisterView(),
            '/change-password': (context) => const ChangePasswordView(),
            '/game/hall': (context) => const GameHallView(),
            '/room/list': (context) => const RoomListView(),
            '/room/create': (context) => const CreateRoomView(),
            '/room/search': (context) => const RoomSearchView(),
          },
        );
      },
    );
  }
}
