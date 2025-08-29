# Ghost GCP 部署工具包

這是一套完整的 Ghost CMS 在 Google Cloud Platform 上的部署和維護工具包。

## 📦 包含文件

### 核心部署文件
- `deploy-ghost-gcp.sh` - 完整自動化部署腳本
- `GHOST_DEPLOYMENT_GUIDE.md` - 詳細部署指南

### 配置模板
- `templates/nginx-ghost-template.conf` - NGINX 反向代理配置模板

### 測試和維護工具
- `test-ghost-site.sh` - 網站功能完整測試腳本
- `ghost-maintenance.sh` - 日常維護管理腳本

## 🚀 快速開始

### 1. 一鍵部署
```bash
chmod +x deploy-ghost-gcp.sh
./deploy-ghost-gcp.sh [項目ID] [實例名稱] [區域]
```

例如：
```bash
./deploy-ghost-gcp.sh fechen-aifactory my-ghost-blog us-central1-a
```

### 2. 測試部署結果
```bash
chmod +x test-ghost-site.sh
./test-ghost-site.sh http://YOUR_IP_ADDRESS
```

### 3. 日常維護
```bash
chmod +x ghost-maintenance.sh

# 查看服務狀態
./ghost-maintenance.sh status

# 重啟服務
./ghost-maintenance.sh restart

# 查看日誌
./ghost-maintenance.sh logs

# 備份數據
./ghost-maintenance.sh backup
```

## 🏗️ 部署架構

```
Internet
    ↓
GCP Load Balancer (可選)
    ↓
Compute Engine VM (Ubuntu 24.04)
├── NGINX (反向代理, 端口 80/443)
└── Ghost (Node.js, 端口 2368)
    ↓
Cloud SQL MySQL 8.0
```

## ✅ 已解決的問題

1. **Migration Lock 問題** - 使用 VM + Ghost CLI 避免容器環境的鎖定問題
2. **NGINX 代理配置** - 正確的反向代理設置，支持 WebSocket
3. **自動化部署** - 完整的端到端自動化部署流程
4. **健康檢查** - 全面的網站功能測試
5. **維護管理** - 便捷的日常維護工具

## 🔧 維護命令速查

```bash
# 服務管理
./ghost-maintenance.sh status     # 查看狀態
./ghost-maintenance.sh restart    # 重啟服務
./ghost-maintenance.sh logs       # 查看日誌

# 數據管理  
./ghost-maintenance.sh backup     # 備份數據
./ghost-maintenance.sh update     # 更新 Ghost

# 故障排除
./ghost-maintenance.sh check-db   # 檢查數據庫
./ghost-maintenance.sh fix-perms  # 修復權限
./ghost-maintenance.sh clean-cache # 清理快取

# SSL 設置
./ghost-maintenance.sh ssl-setup  # 設置 SSL 證書
```

## 📋 系統要求

- **GCP 項目** 已啟用 Compute Engine 和 Cloud SQL API
- **本地環境** 已安裝並配置 gcloud CLI
- **權限** 足夠創建 VM、Cloud SQL、防火牆規則的權限

## 🌐 訪問地址

部署完成後：
- **主站**: http://YOUR_IP_ADDRESS
- **管理面板**: http://YOUR_IP_ADDRESS/ghost/
- **RSS**: http://YOUR_IP_ADDRESS/rss/
- **Sitemap**: http://YOUR_IP_ADDRESS/sitemap.xml

## 🔒 安全建議

1. **使用 SSL 證書** - 通過 `ghost-maintenance.sh ssl-setup` 設置
2. **定期備份** - 使用 `ghost-maintenance.sh backup`
3. **更新 Ghost** - 定期運行 `ghost-maintenance.sh update`
4. **監控日誌** - 定期檢查 `ghost-maintenance.sh logs`

## 🐛 故障排除

### 常見問題

1. **網站顯示 502 錯誤**
   ```bash
   ./ghost-maintenance.sh status
   ./ghost-maintenance.sh restart
   ```

2. **管理面板無法訪問**
   ```bash
   ./ghost-maintenance.sh logs
   ./ghost-maintenance.sh fix-perms
   ```

3. **數據庫連接問題**
   ```bash
   ./ghost-maintenance.sh check-db
   ```

## 📞 支援

如果遇到問題：

1. 查看 `GHOST_DEPLOYMENT_GUIDE.md` 詳細指南
2. 運行 `./test-ghost-site.sh` 診斷問題
3. 檢查 `./ghost-maintenance.sh logs` 日誌
4. 使用維護腳本進行故障排除

## 🎯 特色功能

- ✅ 零停機部署
- ✅ 自動化健康檢查  
- ✅ 完整的備份還原
- ✅ SSL 證書自動設置
- ✅ 性能優化配置
- ✅ 詳細的錯誤診斷

這套工具包已經在生產環境中經過驗證，確保 Ghost 部署的穩定性和可靠性。