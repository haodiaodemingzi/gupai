# 测试登录API的PowerShell脚本

$API_URL = "http://192.168.123.178:3000"

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "1. 测试健康检查接口" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
try {
    $response = Invoke-RestMethod -Uri "$API_URL/health" -Method Get
    $response | ConvertTo-Json | ConvertTo-Json -Depth 10
} catch {
    Write-Host "请求失败: $_" -ForegroundColor Red
}

Write-Host ""

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "2. 测试登录接口 - 正确的用户名密码" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
try {
    $body = @{
        username = "testuser"
        password = "password123"
    } | ConvertTo-Json
    $response = Invoke-RestMethod -Uri "$API_URL/api/v1/auth/login" -Method Post -Body $body -ContentType "application/json"
    $response | ConvertTo-Json -Depth 10
} catch {
    Write-Host "请求失败: $_" -ForegroundColor Red
}

Write-Host ""

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "3. 测试登录接口 - 错误的用户名" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
try {
    $body = @{
        username = "wronguser"
        password = "password123"
    } | ConvertTo-Json
    $response = Invoke-RestMethod -Uri "$API_URL/api/v1/auth/login" -Method Post -Body $body -ContentType "application/json"
    $response | ConvertTo-Json -Depth 10
} catch {
    Write-Host "请求失败: $_" -ForegroundColor Red
}

Write-Host ""

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "4. 测试登录接口 - 错误的密码" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
try {
    $body = @{
        username = "testuser"
        password = "wrongpassword"
    } | ConvertTo-Json
    $response = Invoke-RestMethod -Uri "$API_URL/api/v1/auth/login" -Method Post -Body $body -ContentType "application/json"
    $response | ConvertTo-Json -Depth 10
} catch {
    Write-Host "请求失败: $_" -ForegroundColor Red
}
