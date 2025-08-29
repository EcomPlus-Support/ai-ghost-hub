#!/bin/bash

echo "🚀 使用 Ghost CLI 進行標準安裝..."

# 環境設置
export NODE_ENV=production
export GHOST_INSTALL=/var/lib/ghost
export GHOST_CONTENT=/var/lib/ghost/content

# 創建必要目錄
mkdir -p $GHOST_INSTALL
mkdir -p $GHOST_CONTENT
cd $GHOST_INSTALL

# 等待數據庫連接
echo "⏳ 等待 MySQL 數據庫連接..."
timeout=60
while [ $timeout -gt 0 ]; do
    if node -e "
        const mysql = require('mysql2');
        const conn = mysql.createConnection({
            host: '35.223.234.34',
            user: 'ghost_user',
            password: 'GhostUser2024!',
            database: 'ghost_blog',
            timeout: 10000
        });
        conn.connect((err) => {
            if (err) {
                console.log('數據庫連接失敗:', err.message);
                process.exit(1);
            }
            console.log('數據庫連接成功');
            conn.end();
            process.exit(0);
        });
    " 2>/dev/null; then
        echo "✅ 數據庫連接成功"
        break
    fi
    echo "⏳ 等待數據庫連接... ($timeout 秒剩餘)"
    sleep 2
    timeout=$((timeout - 2))
done

if [ $timeout -le 0 ]; then
    echo "❌ 數據庫連接超時，退出"
    exit 1
fi

# 清理現有安裝（如果存在）
if [ -f "package.json" ]; then
    echo "🧹 清理現有 Ghost 安裝..."
    rm -rf node_modules
    rm -f package*.json
    rm -f yarn.lock
fi

# 使用 npm 直接安裝 Ghost (不使用 Ghost CLI，因為容器環境限制)
echo "📦 安裝 Ghost..."
npm init -y
npm install ghost@6.0.5 mysql2

# 創建配置文件
echo "⚙️ 創建配置文件..."
cat > config.production.json << EOF
{
  "url": "https://ghost-blog-852240148558.us-central1.run.app",
  "server": {
    "port": 8080,
    "host": "0.0.0.0"
  },
  "database": {
    "client": "mysql2",
    "connection": {
      "host": "35.223.234.34",
      "user": "ghost_user",
      "password": "GhostUser2024!",
      "database": "ghost_blog",
      "charset": "utf8mb4"
    },
    "pool": {
      "min": 2,
      "max": 10,
      "acquireTimeoutMillis": 60000,
      "createTimeoutMillis": 60000,
      "idleTimeoutMillis": 60000
    }
  },
  "mail": {
    "transport": "Direct"
  },
  "logging": {
    "transports": ["stdout"]
  },
  "process": "local",
  "paths": {
    "contentPath": "content/"
  }
}
EOF

# 清理數據庫 - 重新開始
echo "🔄 重置數據庫..."
node -e "
const mysql = require('mysql2/promise');
(async () => {
    try {
        const conn = await mysql.createConnection({
            host: '35.223.234.34',
            user: 'ghost_user',
            password: 'GhostUser2024!',
            database: 'ghost_blog'
        });
        
        // 獲取所有表
        const [tables] = await conn.execute('SHOW TABLES');
        console.log('🗑️ 清理', tables.length, '個數據表...');
        
        // 關閉外鍵檢查
        await conn.execute('SET FOREIGN_KEY_CHECKS = 0');
        
        // 刪除所有表
        for (let table of tables) {
            const tableName = Object.values(table)[0];
            await conn.execute(\`DROP TABLE IF EXISTS \${tableName}\`);
        }
        
        // 恢復外鍵檢查
        await conn.execute('SET FOREIGN_KEY_CHECKS = 1');
        
        console.log('✅ 數據庫清理完成');
        await conn.end();
    } catch (err) {
        console.log('清理數據庫時出錯:', err.message);
        process.exit(1);
    }
})();
"

# 使用 Ghost 內建的 knex-migrator 進行初始化
echo "🔧 運行 Ghost 數據庫遷移..."
./node_modules/.bin/knex-migrator init --mgpath node_modules/ghost

if [ $? -ne 0 ]; then
    echo "❌ 數據庫遷移失敗，嘗試直接啟動 Ghost..."
fi

# 設置檔案權限
chown -R node:node /var/lib/ghost
chmod -R 755 /var/lib/ghost

echo "✅ Ghost CLI 風格安裝完成！"
echo "🎯 啟動 Ghost..."

# 啟動 Ghost
exec node node_modules/ghost/index.js