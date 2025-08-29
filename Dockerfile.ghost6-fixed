FROM ghost:6-alpine

# 切換到 root 用戶進行配置
USER root

# 安裝 MySQL 客戶端和其他必要工具
RUN apk add --no-cache mysql-client bash curl

# 創建強化的啟動腳本
COPY ghost6-fixed-startup.sh /usr/local/bin/ghost6-fixed-startup.sh
RUN chmod +x /usr/local/bin/ghost6-fixed-startup.sh

# 確保目錄權限正確
RUN chown -R node:node /var/lib/ghost

# 切換回 node 用戶
USER node

# 設置工作目錄
WORKDIR /var/lib/ghost

# 健康檢查 - 考慮重啟機制
HEALTHCHECK --interval=30s --timeout=10s --start-period=300s --retries=5 \
  CMD curl -f http://localhost:2368/ || exit 1

EXPOSE 2368

# 使用修復版啟動腳本
CMD ["/usr/local/bin/ghost6-fixed-startup.sh"]