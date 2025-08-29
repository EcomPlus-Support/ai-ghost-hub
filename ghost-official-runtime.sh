#!/bin/bash
set -e

echo "🚀 Ghost 官方鏡像啟動..."

# 等待數據庫可用
echo "⏳ 等待 MySQL 數據庫連接..."
timeout=120
while [ $timeout -gt 0 ]; do
    if mysql -h35.223.234.34 -ughost_user -pGhostUser2024! -e "SELECT 1" ghost_blog >/dev/null 2>&1; then
        echo "✅ 數據庫連接成功"
        break
    fi
    echo "⏳ 等待數據庫... ($timeout 秒剩餘)"
    sleep 2
    timeout=$((timeout - 2))
done

if [ $timeout -le 0 ]; then
    echo "❌ 數據庫連接超時"
    exit 1
fi

# 清理數據庫遷移鎖定
echo "🔓 清理數據庫鎖定..."
mysql -h35.223.234.34 -ughost_user -pGhostUser2024! ghost_blog -e "DELETE FROM migrations_lock;" 2>/dev/null || echo "鎖定表不存在，跳過"

echo "🎯 啟動 Ghost..."
# 使用官方 Ghost Docker 入口點
exec docker-entrypoint.sh node current/index.js