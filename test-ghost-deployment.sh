#!/bin/bash
# Ghost 部署測試腳本
set -e

echo "🔍 測試 Ghost 部署..."

# 測試主頁面
echo "📄 測試主頁面..."
STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://35.238.128.235)
if [ "$STATUS" = "200" ]; then
    echo "✅ 主頁面正常 (HTTP $STATUS)"
else
    echo "❌ 主頁面失敗 (HTTP $STATUS)"
    exit 1
fi

# 檢查是否有維護模式
echo "🔧 檢查維護模式..."
MAINTENANCE=$(curl -s http://35.238.128.235 | grep -E -c "We'll be right back|The system is temporarily unavailable|Under Maintenance" 2>/dev/null || echo "0")
GHOST_COUNT=$(curl -s http://35.238.128.235 | grep -c "Ghost" || echo "0")
if [ "$MAINTENANCE" = "0" ] && [ "$GHOST_COUNT" -gt "5" ]; then
    echo "✅ 沒有維護模式，Ghost 內容正常載入"
else
    echo "❌ 檢測到維護模式或內容異常 (維護訊息: $MAINTENANCE, Ghost 內容: $GHOST_COUNT)"
    exit 1
fi

# 測試管理面板
echo "🛠️ 測試管理面板..."
ADMIN_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://35.238.128.235/ghost/)
if [ "$ADMIN_STATUS" = "200" ]; then
    echo "✅ 管理面板正常 (HTTP $ADMIN_STATUS)"
else
    echo "❌ 管理面板失敗 (HTTP $ADMIN_STATUS)"
    exit 1
fi

# 測試 API
echo "🔌 測試 Ghost API..."
API_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://35.238.128.235/ghost/api/v4/admin/site/)
if [ "$API_STATUS" = "401" ]; then
    echo "✅ API 端點正常 (需要認證: HTTP $API_STATUS)"
else
    echo "⚠️  API 狀態: HTTP $API_STATUS"
fi

# 檢查 Ghost 進程
echo "🔄 檢查 Ghost 進程..."
GHOST_RUNNING=$(gcloud compute ssh ghost-production --zone=us-central1-a --command="pgrep -f 'node current/index.js' | wc -l")
if [ "$GHOST_RUNNING" -gt "0" ]; then
    echo "✅ Ghost 進程正在運行 ($GHOST_RUNNING 個進程)"
else
    echo "❌ Ghost 進程未運行"
    exit 1
fi

echo ""
echo "🎉 所有測試通過！"
echo "🔗 網站地址: http://35.238.128.235"
echo "👤 管理地址: http://35.238.128.235/ghost/"
echo ""
echo "🚀 Ghost 已成功部署並運行正常！"