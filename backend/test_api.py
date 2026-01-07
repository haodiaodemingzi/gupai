#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import requests
import json

API_URL = "http://192.168.123.178:3000"

def test_health():
    print("=" * 50)
    print("1. 测试健康检查接口")
    print("=" * 50)
    try:
        response = requests.get(API_URL + "/health")
        print("状态码: {}".format(response.status_code))
        print("响应内容: {}".format(json.dumps(response.json(), ensure_ascii=False, indent=2)))
    except Exception as e:
        print("请求失败: {}".format(e))
    print()

def test_login_success():
    print("=" * 50)
    print("2. 测试登录接口 - 正确的用户名密码")
    print("=" * 50)
    try:
        response = requests.post(
            API_URL + "/api/v1/auth/login",
            json={
                "username": "testuser",
                "password": "password123"
            }
        )
        print("状态码: {}".format(response.status_code))
        print("响应内容: {}".format(json.dumps(response.json(), ensure_ascii=False, indent=2)))
    except Exception as e:
        print("请求失败: {}".format(e))
    print()

def test_login_wrong_username():
    print("=" * 50)
    print("3. 测试登录接口 - 错误的用户名")
    print("=" * 50)
    try:
        response = requests.post(
            API_URL + "/api/v1/auth/login",
            json={
                "username": "wronguser",
                "password": "password123"
            }
        )
        print("状态码: {}".format(response.status_code))
        print("响应内容: {}".format(json.dumps(response.json(), ensure_ascii=False, indent=2)))
    except Exception as e:
        print("请求失败: {}".format(e))
    print()

def test_login_wrong_password():
    print("=" * 50)
    print("4. 测试登录接口 - 错误的密码")
    print("=" * 50)
    try:
        response = requests.post(
            API_URL + "/api/v1/auth/login",
            json={
                "username": "testuser",
                "password": "wrongpassword"
            }
        )
        print("状态码: {}".format(response.status_code))
        print("响应内容: {}".format(json.dumps(response.json(), ensure_ascii=False, indent=2)))
    except Exception as e:
        print("请求失败: {}".format(e))
    print()

if __name__ == "__main__":
    print("\n🧪 开始测试后端API\n")
    test_health()
    test_login_success()
    test_login_wrong_username()
    test_login_wrong_password()
    print("\n✅ 测试完成\n")
