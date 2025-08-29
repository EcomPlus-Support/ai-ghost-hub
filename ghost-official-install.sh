#!/bin/bash
set -e

echo "🚀 Ghost CLI 官方標準安裝流程..."

# 檢查環境
echo "📋 環境檢查:"
echo "   - Node.js: $(node --version)"
echo "   - npm: $(npm --version)"
echo "   - Ghost CLI: $(ghost --version)"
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

# 清理任何現有安裝
if [ -f "package.json" ]; then
    echo "🧹 清理現有安裝..."
    rm -rf node_modules .ghost-cli versions current package*.json
fi

# 清理數據庫遷移鎖定
echo "🔓 清理數據庫鎖定..."
mysql -h35.223.234.34 -ughost_user -pGhostUser2024! ghost_blog -e "DELETE FROM migrations_lock;" 2>/dev/null || echo "鎖定表不存在，跳過"

# 使用 Ghost CLI 進行標準安裝 (不啟動)
echo "📦 執行 Ghost CLI 安裝..."
ghost install \
    --no-prompt \
    --no-stack \
    --no-setup \
    --local \
    --db mysql \
    --dir /var/www/ghost \
    --url https://ghost-blog-852240148558.us-central1.run.app

# 複製生產配置
echo "⚙️ 設置生產配置..."
cp /tmp/config.production.json config.production.json

# 修正文件權限
chown -R ghost:ghost /var/www/ghost

# 執行數據庫設置
echo "🗄️ 初始化數據庫..."
NODE_ENV=production ghost setup --db mysql \
    --no-prompt \
    --dbhost 35.223.234.34 \
    --dbuser ghost_user \
    --dbpass GhostUser2024! \
    --dbname ghost_blog

# 啟動 Ghost
echo "🎯 啟動 Ghost..."
NODE_ENV=production ghost start

# 保持容器運行
echo "✅ Ghost 已啟動，保持服務運行..."
tail -f /var/log/ghost_production.log /dev/null