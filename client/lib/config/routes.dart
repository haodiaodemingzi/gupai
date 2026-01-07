import 'package:flutter/material.dart';
import '../features/auth/views/login_view.dart';
import '../features/home/views/home_view.dart';
import '../features/game_hall/views/game_hall_view.dart';
import '../features/room/views/room_list_view.dart';
import '../features/room/views/create_room_view.dart';
import '../features/room/views/room_detail_view.dart';
import '../features/game/views/game_table_view.dart';
import '../features/room/models/room_model.dart';

class Routes {
  static const String login = '/login';
  static const String home = '/home';
  static const String gameHall = '/game/hall';
  static const String roomList = '/room/list';
  static const String createRoom = '/room/create';
  static const String roomDetail = '/room/detail';
  static const String game = '/game';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(builder: (_) => const LoginView());
      case home:
        return MaterialPageRoute(builder: (_) => const HomeView());
      case gameHall:
        return MaterialPageRoute(builder: (_) => const GameHallView());
      case roomList:
        return MaterialPageRoute(builder: (_) => const RoomListView());
      case createRoom:
        return MaterialPageRoute(builder: (_) => const CreateRoomView());
      case roomDetail:
        final config = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => RoomDetailView(
            config: config,
            isQuickStart: settings.arguments != null &&
                (settings.arguments as Map)['isQuickStart'] == true,
          ),
        );
      case game:
        final room = settings.arguments as RoomModel;
        return MaterialPageRoute(builder: (_) => GameTableView(room: room));
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('未找到路由: ${settings.name}'),
            ),
          ),
        );
    }
  }
}
