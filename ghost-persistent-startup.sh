#!/bin/bash
# Ghost 持續運行啟動腳本
set -e

echo "🚀 Ghost 持續運行啟動..."

# 清理任何現有Ghost進程
sudo pkill -f "node current/index.js" || true

# 切換到ghostuser並啟動Ghost
sudo -u ghostuser bash << 'EOF'
cd /var/www/ghost

# 持續嘗試啟動Ghost直到成功
max_attempts=5
attempt=1

while [ $attempt -le $max_attempts ]; do
    echo "🔄 嘗試啟動 Ghost (第 $attempt 次)..."
    
    # 清理migration lock
    mysql -h35.223.234.34 -ughost_user -pGhostUser2024! ghost_blog -e "DELETE FROM migrations_lock;" 2>/dev/null || true
    
    # 等待2秒確保lock清理完成
    sleep 2
    
    # 啟動Ghost並在背景運行
    NODE_ENV=production nohup node current/index.js > ghost-$attempt.log 2>&1 &
    GHOST_PID=$!
    
    # 等待5秒檢查Ghost是否正常啟動
    sleep 5
    
    # 檢查Ghost是否還在運行
    if kill -0 $GHOST_PID 2>/dev/null; then
        echo "✅ Ghost 成功啟動! PID: $GHOST_PID"
        echo "🔗 網站地址: http://35.238.128.235:2368"
        
        # 測試連接
        sleep 5
        if curl -s http://localhost:2368 >/dev/null; then
            echo "✅ Ghost 網站響應正常"
            break
        else
            echo "⚠️  Ghost 啟動但網站無響應，重試..."
            kill $GHOST_PID || true
        fi
    else
        echo "❌ Ghost 啟動失敗，查看日誌:"
        tail -10 ghost-$attempt.log
    fi
    
    attempt=$((attempt + 1))
    
    if [ $attempt -le $max_attempts ]; then
        echo "⏳ 等待5秒後重試..."
        sleep 5
    fi
done

if [ $attempt -gt $max_attempts ]; then
    echo "❌ Ghost 啟動失敗，已達最大重試次數"
    exit 1
fi

echo "🎉 Ghost 已成功啟動並運行中!"
EOF