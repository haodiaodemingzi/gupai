import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/room_model.dart';

/// HTTP API Client
class ApiClient {
  late final Dio _dio;
  final SharedPreferences _prefs;

  ApiClient(this._prefs) {
    _dio = Dio(BaseOptions(
      baseUrl: 'http://192.168.123.178:3000',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
      },
    ));
  }

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) {
    return _dio.get(path, queryParameters: queryParameters);
  }

  Future<Response> post(String path, {dynamic data}) {
    return _dio.post(path, data: data);
  }
}

class RoomService {
  final ApiClient _apiClient;
  final SharedPreferences _prefs;

  RoomService(this._apiClient, this._prefs);

  /// 创建房间
  Future<RoomModel> createRoom({
    required String name,
    required int configId,
  }) async {
    try {
      final token = _prefs.getString('access_token');
      final response = await _apiClient._dio.post(
        '/api/v1/rooms',
        data: {
          'name': name,
          'config_id': configId,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.data['success'] == false) {
        throw Exception(response.data['error'] ?? '创建房间失败');
      }

      final roomData = response.data;
      return RoomModel.fromJson(roomData);
    } on DioException catch (e) {
      throw Exception(e.response?.data?['error'] ?? '创建房间失败');
    }
  }

  /// 通过房间号获取房间
  Future<RoomModel?> getRoomByCode(String roomCode) async {
    try {
      final token = _prefs.getString('access_token');
      final response = await _apiClient._dio.get(
        '/api/v1/rooms/$roomCode',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.data['success'] == false) {
        if (response.data['error'] == '房间不存在') {
          return null;
        }
        throw Exception(response.data['error'] ?? '获取房间失败');
      }

      return RoomModel.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(e.response?.data?['error'] ?? '获取房间失败');
    }
  }

  /// 获取等待中的房间列表
  Future<List<RoomModel>> getWaitingRooms() async {
    try {
      final token = _prefs.getString('access_token');
      final response = await _apiClient._dio.get(
        '/api/v1/rooms',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.data['rooms'] == null) {
        return [];
      }

      final List<dynamic> rooms = response.data['rooms'];
      return rooms.map((room) => RoomModel.fromJson(room)).toList();
    } on DioException catch (e) {
      throw Exception(e.response?.data?['error'] ?? '获取房间列表失败');
    }
  }

  /// 搜索房间
  Future<List<RoomModel>> searchRooms({
    String? keyword,
    int status = 0,
  }) async {
    try {
      final token = _prefs.getString('access_token');
      final queryParams = <String, dynamic>{
        'status': status,
      };
      if (keyword != null && keyword.isNotEmpty) {
        queryParams['q'] = keyword;
      }

      final response = await _apiClient._dio.get(
        '/api/v1/rooms/search',
        queryParameters: queryParams,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.data['rooms'] == null) {
        return [];
      }

      final List<dynamic> rooms = response.data['rooms'];
      return rooms.map((room) => RoomModel.fromJson(room)).toList();
    } on DioException catch (e) {
      throw Exception(e.response?.data?['error'] ?? '搜索房间失败');
    }
  }
}
