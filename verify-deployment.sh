#!/bin/bash

echo "🔍 驗證 Ghost 部署狀態..."

URL="https://ghost-blog-852240148558.us-central1.run.app"

# 測試主頁
echo "📡 檢查主頁..."
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" $URL)

if [ "$HTTP_CODE" == "200" ]; then
    echo "✅ 網站正常運行 (HTTP $HTTP_CODE)"
    
    # 檢查是否是維護模式
    CONTENT=$(curl -s $URL)
    if echo "$CONTENT" | grep -q "We'll be right back"; then
        echo "❌ 錯誤：網站仍在維護模式！"
        echo "🔍 分析原因..."
        
        # 檢查服務日誌
        echo "📋 最新日誌："
        gcloud run services logs read ghost-blog --region=us-central1 --limit=20 | grep -E "(ERROR|error|WARN|warn|fail)"
        
        echo ""
        echo "🔧 建議修正方案："
        echo "1. 檢查數據庫連接是否正常"
        echo "2. 確認數據庫初始化是否完成"
        echo "3. 驗證 Ghost 配置文件是否正確"
        echo "4. 檢查是否有遷移鎖定問題"
        
        exit 1
    else
        echo "🎉 網站正常運行，非維護模式！"
        
        # 測試管理頁面
        echo "🔍 檢查管理頁面..."
        ADMIN_CODE=$(curl -s -o /dev/null -w "%{http_code}" $URL/ghost/)
        if [ "$ADMIN_CODE" == "200" ] || [ "$ADMIN_CODE" == "302" ]; then
            echo "✅ 管理頁面可訪問"
        else
            echo "⚠️  管理頁面返回: $ADMIN_CODE"
        fi
        
        echo ""
        echo "🚀 部署成功！Ghost 博客完全可用。"
        echo "🔗 訪問地址: $URL"
        echo "👤 管理地址: $URL/ghost/"
    fi
else
    echo "❌ 錯誤：網站返回 HTTP $HTTP_CODE"
    echo "🔍 獲取錯誤詳情..."
    
    # 檢查服務狀態
    echo "📊 服務狀態："
    gcloud run services describe ghost-blog --region=us-central1 --format="value(status.conditions[0].message)"
    
    echo ""
    echo "📋 最新錯誤日誌："
    gcloud run services logs read ghost-blog --region=us-central1 --limit=10 | grep -E "(ERROR|error|fail)"
    
    echo ""
    echo "🔧 建議修正方案："
    echo "1. 檢查 Cloud Run 服務是否正確部署"
    echo "2. 驗證容器是否成功啟動"
    echo "3. 檢查健康檢查配置"
    echo "4. 確認端口配置是否正確"
    
    exit 1
fi