#!/bin/bash
# Ghost 標準安裝命令
set -e

echo "👻 開始 Ghost CLI 標準安裝..."

# 切換到 ghostuser 並安裝 Ghost
sudo -u ghostuser bash << 'EOF'
cd /var/www/ghost

# 執行 Ghost 安裝（使用非互動模式）
ghost install \
  --no-prompt \
  --no-stack \
  --no-setup-linux-user \
  --no-setup-nginx \
  --no-setup-ssl \
  --no-setup-systemd \
  --db mysql \
  --dbhost 35.223.234.34 \
  --dbuser ghost_user \
  --dbpass GhostUser2024! \
  --dbname ghost_blog \
  --url http://35.238.128.235 \
  --dir /var/www/ghost

echo "✅ Ghost 核心安裝完成！"

# 手動設置系統服務
echo "⚙️ 設置 systemd 服務..."
EOF

# 設置 systemd 服務（需要 root 權限）
sudo ghost setup systemd --dir /var/www/ghost

echo "🌐 設置 NGINX 配置..."
sudo ghost setup nginx --dir /var/www/ghost

echo "🚀 啟動 Ghost..."
sudo systemctl enable ghost_35-238-128-235
sudo systemctl start ghost_35-238-128-235

echo "✅ Ghost 安裝並啟動完成！"
echo "🔗 訪問地址: http://35.238.128.235"
echo "👤 管理地址: http://35.238.128.235/ghost/"