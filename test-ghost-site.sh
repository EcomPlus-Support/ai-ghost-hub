#!/bin/bash
# Ghost 網站功能測試腳本
# 使用方法: ./test-ghost-site.sh [SITE_URL]

set -e

# 顏色輸出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_test() {
    echo -e "${BLUE}[TEST]${NC} $1"
}

print_pass() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

print_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# 參數設置
SITE_URL=${1:-"http://35.238.128.235"}
TIMEOUT=${2:-10}

echo "🧪 Ghost 網站測試開始..."
echo "🌐 目標網站: $SITE_URL"
echo "⏱️  超時時間: ${TIMEOUT}s"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 測試計數
TESTS_TOTAL=0
TESTS_PASSED=0
TESTS_FAILED=0

run_test() {
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
}

pass_test() {
    TESTS_PASSED=$((TESTS_PASSED + 1))
    print_pass "$1"
}

fail_test() {
    TESTS_FAILED=$((TESTS_FAILED + 1))
    print_fail "$1"
}

# 1. 測試主頁面連通性
run_test
print_test "測試主頁面連通性..."
MAIN_STATUS=$(curl -s -o /dev/null -w "%{http_code}" --max-time $TIMEOUT $SITE_URL)
if [ "$MAIN_STATUS" = "200" ]; then
    pass_test "主頁面響應正常 (HTTP $MAIN_STATUS)"
else
    fail_test "主頁面連接失敗 (HTTP $MAIN_STATUS)"
fi

# 2. 測試頁面內容
run_test
print_test "測試頁面內容完整性..."
CONTENT=$(curl -s --max-time $TIMEOUT $SITE_URL)
GHOST_ELEMENTS=$(echo "$CONTENT" | grep -c "Ghost" 2>/dev/null || echo "0")
if [ "$GHOST_ELEMENTS" -gt "3" ]; then
    pass_test "頁面內容正常 (發現 $GHOST_ELEMENTS 個 Ghost 元素)"
else
    fail_test "頁面內容異常 (Ghost 元素: $GHOST_ELEMENTS)"
fi

# 3. 檢查維護模式
run_test
print_test "檢查維護模式狀態..."
MAINTENANCE=$(echo "$CONTENT" | grep -c -i "we'll be right back\|under maintenance\|temporarily unavailable" 2>/dev/null || echo "0")
if [ "$MAINTENANCE" = "0" ]; then
    pass_test "網站正常運行 (無維護模式)"
else
    fail_test "檢測到維護模式"
fi

# 4. 測試管理面板
run_test
print_test "測試管理面板訪問..."
ADMIN_STATUS=$(curl -s -o /dev/null -w "%{http_code}" --max-time $TIMEOUT $SITE_URL/ghost/)
if [ "$ADMIN_STATUS" = "200" ]; then
    pass_test "管理面板正常 (HTTP $ADMIN_STATUS)"
elif [ "$ADMIN_STATUS" = "302" ] || [ "$ADMIN_STATUS" = "301" ]; then
    pass_test "管理面板重定向正常 (HTTP $ADMIN_STATUS)"
else
    fail_test "管理面板訪問異常 (HTTP $ADMIN_STATUS)"
fi

# 5. 測試 API 端點
run_test
print_test "測試 Ghost API..."
API_STATUS=$(curl -s -o /dev/null -w "%{http_code}" --max-time $TIMEOUT $SITE_URL/ghost/api/v4/admin/site/)
if [ "$API_STATUS" = "401" ] || [ "$API_STATUS" = "403" ]; then
    pass_test "API 端點正常 (需要認證: HTTP $API_STATUS)"
else
    print_warn "API 狀態未知: HTTP $API_STATUS"
fi

# 6. 測試頁面加載時間
run_test
print_test "測試頁面加載性能..."
LOAD_TIME=$(curl -s -o /dev/null -w "%{time_total}" --max-time $TIMEOUT $SITE_URL)
LOAD_TIME_MS=$(echo "$LOAD_TIME * 1000" | bc 2>/dev/null || echo "$LOAD_TIME ms")
if [ $(echo "$LOAD_TIME < 3.0" | bc 2>/dev/null || echo "0") = "1" ]; then
    pass_test "頁面加載速度良好 (${LOAD_TIME}s)"
else
    print_warn "頁面加載較慢 (${LOAD_TIME}s)"
fi

# 7. 測試響應頭
run_test
print_test "檢查響應頭資訊..."
HEADERS=$(curl -s -I --max-time $TIMEOUT $SITE_URL)
if echo "$HEADERS" | grep -q "X-Powered-By: Express"; then
    pass_test "Ghost 響應頭正常"
else
    fail_test "Ghost 響應頭缺失或異常"
fi

# 8. 測試 RSS Feed
run_test
print_test "測試 RSS Feed..."
RSS_STATUS=$(curl -s -o /dev/null -w "%{http_code}" --max-time $TIMEOUT $SITE_URL/rss/)
if [ "$RSS_STATUS" = "200" ]; then
    pass_test "RSS Feed 正常 (HTTP $RSS_STATUS)"
else
    print_warn "RSS Feed 異常 (HTTP $RSS_STATUS)"
fi

# 9. 測試 Sitemap
run_test
print_test "測試 Sitemap..."
SITEMAP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" --max-time $TIMEOUT $SITE_URL/sitemap.xml)
if [ "$SITEMAP_STATUS" = "200" ]; then
    pass_test "Sitemap 正常 (HTTP $SITEMAP_STATUS)"
else
    print_warn "Sitemap 異常 (HTTP $SITEMAP_STATUS)"
fi

# 10. 測試 Robots.txt
run_test
print_test "測試 Robots.txt..."
ROBOTS_STATUS=$(curl -s -o /dev/null -w "%{http_code}" --max-time $TIMEOUT $SITE_URL/robots.txt)
if [ "$ROBOTS_STATUS" = "200" ]; then
    pass_test "Robots.txt 正常 (HTTP $ROBOTS_STATUS)"
else
    print_warn "Robots.txt 異常 (HTTP $ROBOTS_STATUS)"
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 測試結果統計:"
echo "  總測試數: $TESTS_TOTAL"
echo "  通過: $TESTS_PASSED"
echo "  失敗: $TESTS_FAILED"
echo "  成功率: $(echo "scale=1; $TESTS_PASSED * 100 / $TESTS_TOTAL" | bc 2>/dev/null || echo "N/A")%"

if [ $TESTS_FAILED -eq 0 ]; then
    echo ""
    echo "🎉 所有測試通過！Ghost 部署完全正常"
    echo "🔗 網站地址: $SITE_URL"
    echo "👤 管理地址: $SITE_URL/ghost/"
    exit 0
else
    echo ""
    echo "⚠️  存在 $TESTS_FAILED 個測試失敗，請檢查配置"
    exit 1
fi