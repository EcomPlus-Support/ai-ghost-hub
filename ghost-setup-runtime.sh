#!/bin/bash
set -e

echo "🚀 Ghost 設置並啟動..."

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

# 檢查數據庫是否需要初始化
echo "🗄️ 檢查數據庫狀態..."
table_count=$(mysql -h35.223.234.34 -ughost_user -pGhostUser2024! ghost_blog -sN -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'ghost_blog';" 2>/dev/null || echo "0")

if [ "$table_count" -eq "0" ]; then
    echo "🗄️ 初始化數據庫..."
    cd /var/lib/ghost
    NODE_ENV=production node_modules/.bin/knex-migrator init --mgpath node_modules/ghost
    echo "✅ 數據庫初始化完成"
else
    echo "✅ 數據庫已存在 ($table_count 個表)"
fi

echo "🎯 啟動 Ghost..."
# 使用官方 Ghost Docker 入口點
cd /var/lib/ghost
exec docker-entrypoint.sh node current/index.js