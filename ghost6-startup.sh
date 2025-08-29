#!/bin/bash
set -e

echo "🚀 Ghost 6.0 官方 Docker 啟動..."

# 等待外部 MySQL 數據庫可用
echo "⏳ 等待 MySQL 數據庫連接..."
timeout=120
while [ $timeout -gt 0 ]; do
    if mysql -h"$database__connection__host" -u"$database__connection__user" -p"$database__connection__password" -e "SELECT 1" "$database__connection__database" >/dev/null 2>&1; then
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

# 清理可能的 migration locks (Ghost 6.0 改進的處理方式)
echo "🔓 清理數據庫鎖定..."
mysql -h"$database__connection__host" -u"$database__connection__user" -p"$database__connection__password" "$database__connection__database" -e "DELETE FROM migrations_lock;" 2>/dev/null || echo "鎖定表不存在或已清理"

# 設置優雅關閉處理
cleanup() {
    echo "📝 正在優雅關閉 Ghost..."
    # Ghost 6.0 應該有更好的關閉機制
    kill -TERM $GHOST_PID 2>/dev/null || true
    wait $GHOST_PID 2>/dev/null || true
    # 再次清理 locks
    mysql -h"$database__connection__host" -u"$database__connection__user" -p"$database__connection__password" "$database__connection__database" -e "DELETE FROM migrations_lock;" 2>/dev/null || true
    exit 0
}

trap cleanup SIGTERM SIGINT

echo "🎯 啟動 Ghost 6.0..."

# 使用官方 Ghost Docker 入口點，但在後台運行以便捕獲信號
exec docker-entrypoint.sh node current/index.js &
GHOST_PID=$!

# 等待 Ghost 進程
wait $GHOST_PID