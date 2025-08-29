#!/bin/bash

echo "🚀 Ghost 完整初始化啟動流程..."

# 等待數據庫可用
echo "⏳ 等待數據庫連接..."
timeout=30
while [ $timeout -gt 0 ]; do
    if node -e "
        const mysql = require('mysql2/promise');
        (async () => {
            try {
                const conn = await mysql.createConnection({
                    host: '35.223.234.34',
                    user: 'ghost_user',
                    password: 'GhostUser2024!',
                    database: 'ghost_blog',
                    connectTimeout: 10000
                });
                await conn.end();
                console.log('Database connection successful');
                process.exit(0);
            } catch (err) {
                console.log('Database connection failed:', err.message);
                process.exit(1);
            }
        })();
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

# 運行數據庫初始化檢查
echo "🔍 檢查並初始化數據庫..."
node /var/lib/ghost/init-ghost-db.js

if [ $? -ne 0 ]; then
    echo "❌ 數據庫初始化失敗，退出"
    exit 1
fi

echo "✅ 數據庫初始化檢查完成"

# 創建管理員用戶
echo "👤 檢查並創建管理員用戶..."
node /var/lib/ghost/create-simple-admin.js

if [ $? -ne 0 ]; then
    echo "❌ 創建管理員用戶失敗，退出"
    exit 1
fi

echo "✅ 管理員用戶檢查完成"

# 清理任何可能的遷移鎖定
echo "🔓 清理遷移鎖定..."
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
            await conn.execute('DELETE FROM migrations_lock');
            console.log('✅ 遷移鎖定已清理');
            await conn.end();
        } catch (err) {
            console.log('清理遷移鎖定時出錯:', err.message);
        }
    })();
"

# 設置正確的文件權限
echo "📁 設置文件權限..."
chown -R node:node /var/lib/ghost/content

# 啟動 Ghost
echo "🎯 啟動 Ghost 服務器..."
exec node current/index.js