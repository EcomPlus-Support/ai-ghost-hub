#!/bin/bash
# Ghost Ubuntu 24.04 標準安裝腳本
set -e

echo "🚀 Ghost Ubuntu 標準安裝開始..."

# 步驟1：系統更新
echo "📦 更新系統套件..."
sudo apt-get update -y
sudo apt-get upgrade -y

# 步驟2：創建非 root 用戶
echo "👤 創建 Ghost 用戶..."
sudo adduser --disabled-password --gecos "" ghostuser
sudo usermod -aG sudo ghostuser

# 步驟3：安裝 NGINX
echo "🌐 安裝 NGINX..."
sudo apt-get install -y nginx
sudo systemctl enable nginx
sudo systemctl start nginx

# 步驟4：安裝 MySQL 8.0 客戶端（將使用外部 Cloud SQL）
echo "🗄️ 安裝 MySQL 客戶端..."
sudo apt-get install -y mysql-client-8.0

# 步驟5：安裝 Node.js 22 LTS
echo "⚙️ 安裝 Node.js 22 LTS..."
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt-get install -y nodejs

# 步驟6：安裝 Ghost CLI
echo "👻 安裝 Ghost CLI..."
sudo npm install -g ghost-cli@latest

# 步驟7：創建 Ghost 安裝目錄
echo "📁 創建 Ghost 目錄..."
sudo mkdir -p /var/www/ghost
sudo chown ghostuser:ghostuser /var/www/ghost
sudo chmod 775 /var/www/ghost

# 步驟8：驗證安裝
echo "✅ 驗證安裝..."
echo "Node.js 版本: $(node --version)"
echo "npm 版本: $(npm --version)"
echo "Ghost CLI 版本: $(ghost --version)"

# 步驟9：重構數據庫
echo "🔧 重構 Ghost 數據庫..."
mysql -h35.223.234.34 -ughost_user -pGhostUser2024! << 'EOF'
DROP DATABASE IF EXISTS ghost_blog;
CREATE DATABASE ghost_blog CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
DROP USER IF EXISTS 'ghost_user'@'%';
CREATE USER 'ghost_user'@'%' IDENTIFIED BY 'GhostUser2024!';
GRANT ALL PRIVILEGES ON ghost_blog.* TO 'ghost_user'@'%';
FLUSH PRIVILEGES;
EOF

echo "✅ 系統準備完成！準備安裝 Ghost..."
echo ""
echo "下一步指令："
echo "1. sudo su - ghostuser"
echo "2. cd /var/www/ghost"  
echo "3. ghost install"