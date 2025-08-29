# Ghost GCP 部署指南

## 部署方案概述

這是經過驗證的 Ghost 部署方案，使用 Google Cloud Platform 的 Compute Engine VM + Ghost CLI 的標準安裝方式。

### 技術架構
- **GCE VM**: Ubuntu 24.04 LTS
- **Ghost**: 最新版本 (通過 Ghost CLI 安裝)
- **Database**: Cloud SQL MySQL 8.0
- **Web Server**: NGINX (反向代理)
- **Domain**: IP 直接訪問或自定義域名
- **SSL**: 可選 (通過 Ghost CLI 或 Let's Encrypt)

### 為什麼選擇這個方案？

1. **穩定性高** - 避免了容器環境的 migration lock 問題
2. **官方支持** - 使用 Ghost CLI 標準安裝流程
3. **易維護** - systemd 服務管理，NGINX 成熟配置
4. **可擴展** - 支持 SSL、自定義域名、CDN 等
5. **成本效益** - 單 VM 部署，資源利用率高

## 前置需求

### GCP 設置
- 啟用 Compute Engine API
- 啟用 Cloud SQL API
- 配置 gcloud CLI

### 本地工具
- gcloud CLI
- SSH key 設置

## 部署流程

### 1. 創建 Cloud SQL 實例
### 2. 創建 GCE VM 實例
### 3. 安裝基礎環境
### 4. 安裝 Ghost CLI
### 5. 配置 NGINX 反向代理
### 6. 測試部署結果

詳細步驟請參考對應的自動化腳本。

## 故障排除

### 常見問題
1. **Migration Lock 錯誤** - 在 VM 環境下極少發生
2. **NGINX 配置錯誤** - 檢查代理設置
3. **防火牆問題** - 確保端口 80、443、2368 開放
4. **Ghost 進程異常** - 檢查日誌和 systemd 狀態

### 日誌位置
- Ghost 日誌: `/var/www/ghost/content/logs/`
- NGINX 日誌: `/var/log/nginx/`
- 系統日誌: `journalctl -u ghost_*`

## 維護指令

```bash
# 重啟 Ghost
sudo systemctl restart ghost_*

# 檢查狀態
sudo systemctl status ghost_*

# 查看日誌
sudo journalctl -u ghost_* -f

# 更新 Ghost
cd /var/www/ghost
ghost update
```