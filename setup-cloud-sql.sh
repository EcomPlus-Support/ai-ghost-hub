#!/bin/bash

echo "🔧 設置 Cloud SQL 數據庫..."

# 等待實例準備完成
echo "⏳ 等待 SQL 實例就緒..."
while true; do
    STATE=$(gcloud sql instances describe ghost-prod-db --format="value(state)" 2>/dev/null)
    if [ "$STATE" == "RUNNABLE" ]; then
        echo "✅ SQL 實例已就緒"
        break
    fi
    echo "⏳ 實例狀態: $STATE，繼續等待..."
    sleep 10
done

# 獲取實例 IP
INSTANCE_IP=$(gcloud sql instances describe ghost-prod-db --format="value(ipAddresses[0].ipAddress)")
echo "📍 實例 IP: $INSTANCE_IP"

# 設置 root 密碼
echo "🔐 設置 root 密碼..."
gcloud sql users set-password root \
    --instance=ghost-prod-db \
    --password=GhostRoot2024!

# 創建數據庫
echo "📊 創建 ghost_production 數據庫..."
gcloud sql databases create ghost_production \
    --instance=ghost-prod-db \
    --charset=utf8mb4 \
    --collation=utf8mb4_unicode_ci

# 創建 Ghost 用戶
echo "👤 創建 Ghost 用戶..."
gcloud sql users create ghost_user \
    --instance=ghost-prod-db \
    --password=GhostProd2024!

echo "✅ Cloud SQL 設置完成！"
echo "📝 連接資訊："
echo "   Host: $INSTANCE_IP"
echo "   Database: ghost_production"
echo "   User: ghost_user"
echo "   Password: GhostProd2024!"