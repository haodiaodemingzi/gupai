import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../storage/token_storage.dart';

/// WebSocket Message
class WebSocketMessage {
  final String type;
  final Map<String, dynamic>? payload;
  final String? id;
  final int? ts;

  WebSocketMessage({
    required this.type,
    this.payload,
    this.id,
    this.ts,
  });

  factory WebSocketMessage.fromJson(Map<String, dynamic> json) {
    return WebSocketMessage(
      type: json['type'] as String,
      payload: json['payload'] as Map<String, dynamic>?,
      id: json['id'] as String?,
      ts: json['ts'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      if (payload != null) 'payload': payload,
      if (id != null) 'id': id,
      if (ts != null) 'ts': ts,
    };
  }
}

/// WebSocket Message Types
class MessageTypes {
  static const String ping = 'Ping';
  static const String pong = 'Pong';
  static const String connected = 'Connected';
  static const String matchJoin = 'C2S_MATCH_JOIN';
  static const String matchSuccess = 'S2C_MATCH_SUCCESS';
  static const String gameStart = 'S2C_GAME_START';
  static const String landlordTurn = 'S2C_LANDLORD_TURN';
  static const String landlordCall = 'C2S_LANDLORD_CALL';
  static const String landlordResult = 'S2C_LANDLORD_RESULT';
  static const String playTurn = 'S2C_PLAY_TURN';
  static const String playCards = 'C2S_PLAY_CARDS';
  static const String playCardsBroadcast = 'S2C_PLAY_CARDS_BROADCAST';
  static const String gameOver = 'S2C_GAME_OVER';
}

/// WebSocket Connection States
enum WebSocketState {
  disconnected,
  connecting,
  connected,
  error,
}

/// WebSocket Service
class WebSocketService {
  WebSocketChannel? _channel;
  final StreamController<WebSocketMessage> _messageController = StreamController<WebSocketMessage>.broadcast();
  final StreamController<WebSocketState> _stateController = StreamController<WebSocketState>.broadcast();
  Timer? _heartbeatTimer;
  final TokenStorage _tokenStorage;

  WebSocketService(this._tokenStorage);

  factory WebSocketService.create(TokenStorage tokenStorage) {
    return WebSocketService(tokenStorage);
  }

  /// Message stream
  Stream<WebSocketMessage> get messageStream => _messageController.stream;

  /// State stream
  Stream<WebSocketState> get stateStream => _stateController.stream;

  /// Current state
  WebSocketState _currentState = WebSocketState.disconnected;
  WebSocketState get currentState => _currentState;

  /// Connect to WebSocket
  Future<void> connect(String userId) async {
    if (_currentState == WebSocketState.connected ||
        _currentState == WebSocketState.connecting) {
      return;
    }

    _updateState(WebSocketState.connecting);

    try {
      final uri = Uri.parse('${ApiConfig.wsUrl}/ws/$userId');
      _channel = WebSocketChannel.connect(uri);
      _channel!.stream.listen(
        _onMessage,
        onDone: _onDone,
        onError: _onError,
      );

      // Start heartbeat
      _startHeartbeat();

      if (kDebugMode) {
        print('WebSocket connected to $uri');
      }
    } catch (e) {
      if (kDebugMode) {
        print('WebSocket connection error: $e');
      }
      _updateState(WebSocketState.error);
      _scheduleReconnect(userId);
    }
  }

  /// Disconnect from WebSocket
  void disconnect() {
    _heartbeatTimer?.cancel();
    _channel?.sink.close();
    _channel = null;
    _updateState(WebSocketState.disconnected);

    if (kDebugMode) {
      print('WebSocket disconnected');
    }
  }

  /// Send message
  void send(WebSocketMessage message) {
    if (_currentState != WebSocketState.connected) {
      if (kDebugMode) {
        print('WebSocket not connected, cannot send message');
      }
      return;
    }

    try {
      final json = jsonEncode(message.toJson());
      _channel?.sink.add(json);

      if (kDebugMode) {
        print('WebSocket sent: $json');
      }
    } catch (e) {
      if (kDebugMode) {
        print('WebSocket send error: $e');
      }
    }
  }

  /// Handle incoming message
  void _onMessage(dynamic message) {
    try {
      final json = jsonDecode(message as String) as Map<String, dynamic>;
      final wsMessage = WebSocketMessage.fromJson(json);

      _messageController.add(wsMessage);

      // Handle pong response
      if (wsMessage.type == MessageTypes.pong) {
        if (kDebugMode) {
          print('WebSocket received Pong');
        }
      }

      if (kDebugMode) {
        print('WebSocket received: $json');
      }
    } catch (e) {
      if (kDebugMode) {
        print('WebSocket message parse error: $e');
      }
    }
  }

  /// Handle connection done
  Future<void> _onDone() async {
    if (kDebugMode) {
      print('WebSocket connection closed');
    }
    _updateState(WebSocketState.disconnected);
    final userId = await _tokenStorage.getUserId() ?? '';
    _scheduleReconnect(userId);
  }

  /// Handle error
  Future<void> _onError(dynamic error) async {
    if (kDebugMode) {
      print('WebSocket error: $error');
    }
    _updateState(WebSocketState.error);
    _channel?.sink.close();
    final userId = await _tokenStorage.getUserId() ?? '';
    _scheduleReconnect(userId);
  }

  /// Update state
  void _updateState(WebSocketState newState) {
    if (_currentState != newState) {
      _currentState = newState;
      _stateController.add(newState);

      if (newState == WebSocketState.connected) {
        // Send connection ack
        send(WebSocketMessage(type: MessageTypes.ping));
      }
    }
  }

  /// Start heartbeat (ping every 30 seconds)
  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (_currentState == WebSocketState.connected) {
          send(WebSocketMessage(type: MessageTypes.ping));
        }
      },
    );
  }

  /// Schedule reconnect with exponential backoff
  void _scheduleReconnect(String userId) {
    if (_currentState == WebSocketState.connecting) {
      return;
    }

    // Exponential backoff: 1s, 2s, 4s, 8s, 16s, max 30s
    final delays = [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
      Duration(seconds: 16),
      Duration(seconds: 30),
    ];

    for (final delay in delays) {
      Future.delayed(delay, () {
        if (_currentState == WebSocketState.disconnected ||
            _currentState == WebSocketState.error) {
          connect(userId);
        }
      });
    }
  }

  /// Dispose
  void dispose() {
    _heartbeatTimer?.cancel();
    _channel?.sink.close();
    _messageController.close();
    _stateController.close();
  }
}
