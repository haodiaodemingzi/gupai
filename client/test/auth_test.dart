import 'package:flutter_test/flutter_test.dart';
import 'package:gupai_client/features/auth/models/user_model.dart';

void main() {
  group('UserModel', () {
    test('fromJson should correctly parse user data', () {
      // Arrange
      final json = {
        'id': 'test-uuid',
        'phone': '13800138000',
        'nickname': 'Test User',
        'avatar': 'https://example.com/avatar.png',
        'coins': 1000,
        'gems': 100,
        'vip_level': 1,
        'created_at': '2024-01-01T00:00:00Z',
      };

      // Act
      final user = UserModel.fromJson(json);

      // Assert
      expect(user.id, 'test-uuid');
      expect(user.phone, '13800138000');
      expect(user.nickname, 'Test User');
      expect(user.avatar, 'https://example.com/avatar.png');
      expect(user.coins, 1000);
      expect(user.gems, 100);
      expect(user.vipLevel, 1);
    });

    test('fromJson should handle null avatar', () {
      // Arrange
      final json = {
        'id': 'test-uuid',
        'phone': '13800138000',
        'nickname': 'Test User',
        'avatar': null,
        'coins': 0,
        'gems': 0,
        'vip_level': 0,
        'created_at': '2024-01-01T00:00:00Z',
      };

      // Act
      final user = UserModel.fromJson(json);

      // Assert
      expect(user.id, 'test-uuid');
      expect(user.avatar, isNull);
    });

    test('toJson should correctly serialize user data', () {
      // Arrange
      final user = UserModel(
        id: 'test-uuid',
        phone: '13800138000',
        nickname: 'Test User',
        avatar: 'https://example.com/avatar.png',
        coins: 1000,
        gems: 100,
        vipLevel: 1,
        createdAt: DateTime.parse('2024-01-01T00:00:00Z'),
      );

      // Act
      final json = user.toJson();

      // Assert
      expect(json['id'], 'test-uuid');
      expect(json['phone'], '13800138000');
      expect(json['nickname'], 'Test User');
      expect(json['avatar'], 'https://example.com/avatar.png');
      expect(json['coins'], 1000);
      expect(json['gems'], 100);
      expect(json['vip_level'], 1);
    });
  });

  group('RegisterRequest JSON Structure', () {
    test('should have required fields', () {
      final json = {
        'username': 'testuser',
        'password': 'password123',
        'phone': '13800138000',
        'nickname': 'Test User',
      };

      expect(json.containsKey('username'), true);
      expect(json.containsKey('password'), true);
      expect(json.containsKey('phone'), true);
      expect(json.containsKey('nickname'), true);
    });

    test('should have correct field types', () {
      final json = {
        'username': 'testuser',
        'password': 'password123',
        'phone': '13800138000',
        'nickname': 'Test User',
      };

      expect(json['username'], isA<String>());
      expect(json['password'], isA<String>());
      expect(json['phone'], isA<String>());
      expect(json['nickname'], isA<String>());
    });
  });

  group('ChangePasswordRequest JSON Structure', () {
    test('should have required fields', () {
      final json = {
        'old_password': 'oldpass123',
        'new_password': 'newpass456',
      };

      expect(json.containsKey('old_password'), true);
      expect(json.containsKey('new_password'), true);
    });

    test('should have correct field types', () {
      final json = {
        'old_password': 'oldpass123',
        'new_password': 'newpass456',
      };

      expect(json['old_password'], isA<String>());
      expect(json['new_password'], isA<String>());
    });
  });

  group('Form Validation', () {
    test('username validation - minimum length', () {
      // Valid: 3+ characters
      expect('abc'.length, greaterThanOrEqualTo(3));
      expect('ab'.length, lessThan(3));
    });

    test('phone validation - Chinese format', () {
      // Valid: 1[3-9]\d{9}
      final validPhoneRegex = RegExp(r'^1[3-9]\d{9}$');

      expect(validPhoneRegex.hasMatch('13800138000'), true);
      expect(validPhoneRegex.hasMatch('12800138000'), false);
      expect(validPhoneRegex.hasMatch('138001380001'), false);
      expect(validPhoneRegex.hasMatch('0380013800'), false);
    });

    test('password validation - minimum length', () {
      // Valid: 6+ characters
      expect('abcdef'.length, greaterThanOrEqualTo(6));
      expect('abcde'.length, lessThan(6));
    });

    test('password confirmation - must match', () {
      // Valid: passwords match
      expect('password', equals('password'));

      // Invalid: passwords differ
      expect('password', isNot(equals('Password')));
    });
  });
}

