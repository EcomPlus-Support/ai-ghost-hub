#!/bin/bash
set -e

echo "🚀 Ghost 容器直接安裝流程..."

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

# 直接安裝 Ghost (不使用 CLI)
echo "📦 安裝 Ghost..."
npm install ghost@latest --production

# 創建必要的目錄結構
echo "📁 創建目錄結構..."
mkdir -p content/themes content/images content/apps content/logs content/data content/settings

# 複製生產配置
echo "⚙️ 設置生產配置..."
cp /tmp/config.production.json config.production.json

# 初始化數據庫
echo "🗄️ 初始化數據庫..."
NODE_ENV=production node_modules/.bin/knex-migrator init --mgpath node_modules/ghost

# 啟動 Ghost
echo "🎯 啟動 Ghost..."
NODE_ENV=production node index.js