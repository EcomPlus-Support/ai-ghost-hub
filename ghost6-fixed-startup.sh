#!/bin/bash
set -e

echo "🚀 Ghost 6.0 - 修復 Migration Lock 啟動..."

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

# 強力清理所有可能的 migration locks 和相關狀態
echo "🔧 強力清理數據庫 Migration Lock..."
mysql -h"$database__connection__host" -u"$database__connection__user" -p"$database__connection__password" "$database__connection__database" << 'EOF'
DELETE FROM migrations_lock;
DELETE FROM settings WHERE `key` LIKE '%migration%';
DELETE FROM settings WHERE `key` = 'db_hash';
UPDATE settings SET value = CONCAT('reset_', UNIX_TIMESTAMP()) WHERE `key` = 'databaseVersion';
EOF

echo "✅ Migration Lock 清理完成"

# 創建強力監控和自動修復函數
monitor_and_fix() {
    while true; do
        sleep 30  # 每30秒檢查一次
        
        # 檢查 Ghost 進程是否還在運行
        if ! kill -0 $GHOST_PID 2>/dev/null; then
            echo "⚠️ Ghost 進程已停止，清理 locks 並重啟..."
            mysql -h"$database__connection__host" -u"$database__connection__user" -p"$database__connection__password" "$database__connection__database" -e "DELETE FROM migrations_lock;" 2>/dev/null || true
            break
        fi
        
        # 主動清理任何新的 migration locks
        mysql -h"$database__connection__host" -u"$database__connection__user" -p"$database__connection__password" "$database__connection__database" -e "DELETE FROM migrations_lock WHERE locked_at < DATE_SUB(NOW(), INTERVAL 30 SECOND);" 2>/dev/null || true
    done
}

# 設置優雅關閉處理
cleanup() {
    echo "📝 正在優雅關閉 Ghost..."
    kill -TERM $GHOST_PID 2>/dev/null || true
    wait $GHOST_PID 2>/dev/null || true
    
    # 最終清理
    mysql -h"$database__connection__host" -u"$database__connection__user" -p"$database__connection__password" "$database__connection__database" << 'EOF'
DELETE FROM migrations_lock;
EOF
    echo "✅ 清理完成，優雅退出"
    exit 0
}

trap cleanup SIGTERM SIGINT

echo "🎯 啟動 Ghost 6.0..."

# 啟動 Ghost 並在背景運行監控
docker-entrypoint.sh node current/index.js &
GHOST_PID=$!

# 啟動監控進程
monitor_and_fix &
MONITOR_PID=$!

# 等待主進程
wait $GHOST_PID
GHOST_EXIT_CODE=$?

# 清理監控進程
kill $MONITOR_PID 2>/dev/null || true

if [ $GHOST_EXIT_CODE -ne 0 ]; then
    echo "⚠️ Ghost 異常退出 (代碼: $GHOST_EXIT_CODE)，清理後重啟..."
    cleanup
    exec "$0"  # 重啟腳本
fi