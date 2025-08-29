#!/bin/bash
echo "🔍 測試 Ghost 網站..."

# 測試主頁面
STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://35.238.128.235)
GHOST_COUNT=$(curl -s http://35.238.128.235 | grep -c "Ghost" 2>/dev/null || echo "0")
MAINTENANCE=$(curl -s http://35.238.128.235 | grep -c "We'll be right back" 2>/dev/null || echo "0")

echo "🌐 網站狀態: HTTP $STATUS"
echo "👻 Ghost 內容數量: $GHOST_COUNT"
echo "🔧 維護模式標記: $MAINTENANCE"

if [ "$STATUS" = "200" ] && [ "$GHOST_COUNT" -gt "5" ] && [ "$MAINTENANCE" = "0" ]; then
    echo ""
    echo "✅ 測試通過！Ghost 網站運行正常"
    echo "🔗 主站: http://35.238.128.235"
    echo "👤 管理: http://35.238.128.235/ghost/"
else
    echo ""
    echo "❌ 測試失敗！請檢查配置"
    exit 1
fi