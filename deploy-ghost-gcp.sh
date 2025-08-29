#!/bin/bash
# Ghost GCP 完整部署腳本
# 使用方法: ./deploy-ghost-gcp.sh [PROJECT_ID] [INSTANCE_NAME] [EXTERNAL_IP]

set -e

# 顏色輸出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印彩色消息
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 參數設置
PROJECT_ID=${1:-"fechen-aifactory"}
INSTANCE_NAME=${2:-"ghost-production"}
ZONE=${3:-"us-central1-a"}
MACHINE_TYPE=${4:-"e2-standard-2"}

# 數據庫配置
DB_INSTANCE_NAME="ghost-mysql"
DB_NAME="ghost_blog"
DB_USER="ghost_user"
DB_PASSWORD="GhostUser2024!"

print_status "開始 Ghost GCP 部署流程..."
print_status "項目ID: $PROJECT_ID"
print_status "實例名稱: $INSTANCE_NAME"
print_status "區域: $ZONE"

# 1. 設置 GCP 項目
print_status "設置 GCP 項目..."
gcloud config set project $PROJECT_ID

# 2. 檢查並創建 Cloud SQL 實例
print_status "檢查 Cloud SQL 實例..."
if ! gcloud sql instances describe $DB_INSTANCE_NAME &>/dev/null; then
    print_status "創建 Cloud SQL 實例..."
    gcloud sql instances create $DB_INSTANCE_NAME \
        --database-version=MYSQL_8_0 \
        --tier=db-f1-micro \
        --region=us-central1 \
        --authorized-networks=0.0.0.0/0 \
        --storage-type=SSD \
        --storage-size=10GB
        
    print_status "創建數據庫..."
    gcloud sql databases create $DB_NAME --instance=$DB_INSTANCE_NAME
    
    print_status "創建數據庫用戶..."
    gcloud sql users create $DB_USER \
        --instance=$DB_INSTANCE_NAME \
        --password=$DB_PASSWORD
else
    print_success "Cloud SQL 實例已存在"
fi

# 獲取數據庫 IP
DB_IP=$(gcloud sql instances describe $DB_INSTANCE_NAME --format="value(ipAddresses[0].ipAddress)")
print_status "數據庫 IP: $DB_IP"

# 3. 檢查並創建防火牆規則
print_status "設置防火牆規則..."
if ! gcloud compute firewall-rules describe allow-ghost-http &>/dev/null; then
    gcloud compute firewall-rules create allow-ghost-http \
        --allow tcp:80,tcp:443,tcp:2368 \
        --source-ranges 0.0.0.0/0 \
        --description "Allow HTTP, HTTPS and Ghost direct access"
else
    print_success "防火牆規則已存在"
fi

# 4. 檢查並創建 VM 實例
print_status "檢查 VM 實例..."
if ! gcloud compute instances describe $INSTANCE_NAME --zone=$ZONE &>/dev/null; then
    print_status "創建 VM 實例..."
    gcloud compute instances create $INSTANCE_NAME \
        --zone=$ZONE \
        --machine-type=$MACHINE_TYPE \
        --network-interface=network-tier=PREMIUM,subnet=default \
        --maintenance-policy=MIGRATE \
        --provisioning-model=STANDARD \
        --image=ubuntu-2404-noble-amd64-v20240809 \
        --image-project=ubuntu-os-cloud \
        --boot-disk-size=20GB \
        --boot-disk-type=pd-standard \
        --boot-disk-device-name=$INSTANCE_NAME \
        --no-shielded-secure-boot \
        --shielded-vtpm \
        --shielded-integrity-monitoring \
        --labels=environment=production,service=ghost \
        --reservation-affinity=any
else
    print_success "VM 實例已存在"
fi

# 獲取外部 IP
EXTERNAL_IP=$(gcloud compute instances describe $INSTANCE_NAME --zone=$ZONE --format="value(networkInterfaces[0].accessConfigs[0].natIP)")
print_status "VM 外部 IP: $EXTERNAL_IP"

# 5. 等待實例啟動
print_status "等待實例完全啟動..."
sleep 30

# 6. 安裝基礎環境
print_status "安裝基礎環境..."
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
    # 更新系統
    sudo apt update && sudo apt upgrade -y
    
    # 安裝基礎工具
    sudo apt install -y curl wget gnupg2 software-properties-common apt-transport-https ca-certificates nginx mysql-client
    
    # 安裝 Node.js 22 LTS
    curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
    sudo apt install -y nodejs
    
    # 驗證安裝
    node --version
    npm --version
    nginx -v
"

# 7. 創建 Ghost 用戶和目錄
print_status "創建 Ghost 用戶和目錄..."
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
    # 創建 ghostuser
    sudo adduser --system --group --home /var/www/ghost ghostuser
    sudo mkdir -p /var/www/ghost
    sudo chown ghostuser:ghostuser /var/www/ghost
    sudo chmod 755 /var/www/ghost
"

# 8. 安裝 Ghost CLI
print_status "安裝 Ghost CLI..."
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
    # 全局安裝 Ghost CLI
    sudo npm install ghost-cli@latest -g
    
    # 驗證安裝
    ghost --version
"

# 9. 安裝 Ghost
print_status "執行 Ghost 安裝..."
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
    # 切換到 ghostuser 並安裝 Ghost
    sudo -u ghostuser bash << 'EOF'
cd /var/www/ghost

# 清理 migration lock (預防措施)
mysql -h$DB_IP -u$DB_USER -p$DB_PASSWORD $DB_NAME -e \"DELETE FROM migrations_lock;\" 2>/dev/null || true

# 執行 Ghost 安裝
ghost install \\
  --no-prompt \\
  --no-stack \\
  --no-setup-linux-user \\
  --no-setup-nginx \\
  --no-setup-ssl \\
  --db mysql \\
  --dbhost $DB_IP \\
  --dbuser $DB_USER \\
  --dbpass $DB_PASSWORD \\
  --dbname $DB_NAME \\
  --url http://$EXTERNAL_IP \\
  --dir /var/www/ghost

echo \"Ghost 核心安裝完成！\"
EOF
"

# 10. 設置 systemd 服務
print_status "設置 systemd 服務..."
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
    cd /var/www/ghost
    sudo ghost setup systemd --dir /var/www/ghost
    
    # 啟用並啟動服務
    sudo systemctl enable ghost_${EXTERNAL_IP//./-}
    sudo systemctl start ghost_${EXTERNAL_IP//./-}
"

# 11. 配置 NGINX 反向代理
print_status "配置 NGINX..."

# 創建 NGINX 配置文件
cat > /tmp/nginx-ghost.conf << EOF
server {
    listen 80;
    server_name $EXTERNAL_IP;

    location / {
        proxy_pass http://127.0.0.1:2368;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        
        # Websocket support for Ghost admin
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        
        # Timeout settings
        proxy_connect_timeout       60s;
        proxy_send_timeout          60s;
        proxy_read_timeout          60s;
    }
    
    # Handle Ghost admin specifically
    location ^~ /ghost/ {
        proxy_pass http://127.0.0.1:2368;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
EOF

# 上傳並配置 NGINX
gcloud compute scp /tmp/nginx-ghost.conf $INSTANCE_NAME:/tmp/nginx-ghost.conf --zone=$ZONE

gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
    # 配置 NGINX
    sudo cp /tmp/nginx-ghost.conf /etc/nginx/sites-available/ghost
    sudo rm -f /etc/nginx/sites-enabled/default
    sudo ln -sf /etc/nginx/sites-available/ghost /etc/nginx/sites-enabled/ghost
    
    # 測試並重載配置
    sudo nginx -t
    sudo systemctl reload nginx
"

# 清理臨時文件
rm -f /tmp/nginx-ghost.conf

# 12. 最終測試
print_status "執行部署測試..."
sleep 10

# 測試主頁面
STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://$EXTERNAL_IP)
if [ "$STATUS" = "200" ]; then
    print_success "主頁面測試通過 (HTTP $STATUS)"
else
    print_error "主頁面測試失敗 (HTTP $STATUS)"
    exit 1
fi

# 測試管理面板
ADMIN_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://$EXTERNAL_IP/ghost/)
if [ "$ADMIN_STATUS" = "200" ]; then
    print_success "管理面板測試通過 (HTTP $ADMIN_STATUS)"
else
    print_warning "管理面板狀態: HTTP $ADMIN_STATUS"
fi

# 檢查內容
GHOST_COUNT=$(curl -s http://$EXTERNAL_IP | grep -c "Ghost" 2>/dev/null || echo "0")
if [ "$GHOST_COUNT" -gt "5" ]; then
    print_success "頁面內容正常 (發現 $GHOST_COUNT 個 Ghost 元素)"
else
    print_warning "頁面內容可能異常 (Ghost 元素: $GHOST_COUNT)"
fi

echo ""
print_success "🎉 Ghost 部署完成！"
echo ""
echo "📊 部署摘要:"
echo "  🌐 網站地址: http://$EXTERNAL_IP"
echo "  👤 管理面板: http://$EXTERNAL_IP/ghost/"
echo "  🖥️  VM 實例: $INSTANCE_NAME"
echo "  🗄️  數據庫: $DB_INSTANCE_NAME ($DB_IP)"
echo ""
echo "🔧 管理指令:"
echo "  重啟 Ghost: gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command=\"sudo systemctl restart ghost_${EXTERNAL_IP//./-}\""
echo "  查看日誌: gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command=\"sudo journalctl -u ghost_${EXTERNAL_IP//./-} -f\""
echo "  SSH 連接: gcloud compute ssh $INSTANCE_NAME --zone=$ZONE"
echo ""
print_success "部署完成！"