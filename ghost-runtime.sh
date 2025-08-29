#!/bin/bash
set -e

echo "🚀 Ghost 運行時啟動..."

# 檢查環境
echo "📋 環境檢查:"
echo "   - Node.js: $(node --version)"
echo "   - npm: $(npm --version)"
echo "   - 工作目錄: $(pwd)"
echo "   - 用戶: $(whoami)"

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

# 初始化數據庫（如果需要）
echo "🗄️ 檢查數據庫初始化..."
table_count=$(mysql -h35.223.234.34 -ughost_user -pGhostUser2024! ghost_blog -sN -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'ghost_blog';")

if [ "$table_count" -eq "0" ]; then
    echo "🗄️ 初始化數據庫結構..."
    NODE_ENV=production node_modules/.bin/knex-migrator init --mgpath node_modules/ghost || echo "初始化失敗，繼續嘗試..."
fi

echo "🎯 啟動 Ghost..."
# 直接啟動 Ghost
NODE_ENV=production node node_modules/ghost/index.js