#!/bin/bash

echo "🚀 Ghost 啟動準備..."

# 清理任何殘留的遷移鎖定
echo "🔓 清理遷移鎖定..."
node -e "
const mysql = require('mysql2');
const conn = mysql.createConnection({
    host: '35.223.234.34',
    user: 'ghost_user',
    password: 'GhostUser2024!',
    database: 'ghost_blog'
});
conn.connect(err => {
    if (!err) {
        conn.query('DELETE FROM migrations_lock', () => {
            console.log('✅ 遷移鎖定已清理');
            conn.end();
        });
    }
});
" || echo "跳過鎖定清理"

# 等待一秒確保清理完成
sleep 1

# 啟動 Ghost
echo "🎯 啟動 Ghost..."
exec node current/index.js