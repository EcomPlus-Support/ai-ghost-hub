#!/bin/bash
# Ghost 維護管理腳本
# 提供常用的 Ghost 維護操作

set -e

# 顏色輸出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() {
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

# 默認配置
INSTANCE_NAME="ghost-production"
ZONE="us-central1-a"
GHOST_DIR="/var/www/ghost"

show_help() {
    echo "Ghost 維護管理腳本"
    echo ""
    echo "使用方法:"
    echo "  $0 [選項]"
    echo ""
    echo "選項:"
    echo "  status      - 查看 Ghost 服務狀態"
    echo "  restart     - 重啟 Ghost 服務"
    echo "  logs        - 查看 Ghost 日誌"
    echo "  update      - 更新 Ghost 到最新版本" 
    echo "  backup      - 備份 Ghost 數據"
    echo "  restore     - 還原 Ghost 數據"
    echo "  clean-cache - 清理 Ghost 快取"
    echo "  check-db    - 檢查數據庫連接"
    echo "  fix-perms   - 修復文件權限"
    echo "  ssl-setup   - 設置 SSL 證書"
    echo "  test        - 執行網站測試"
    echo "  help        - 顯示此幫助訊息"
    echo ""
}

# 遠程執行命令
remote_exec() {
    gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="$1"
}

# 檢查 Ghost 服務狀態
check_status() {
    print_info "檢查 Ghost 服務狀態..."
    remote_exec "sudo systemctl status ghost_* --no-pager -l"
    
    print_info "檢查 NGINX 狀態..."
    remote_exec "sudo systemctl status nginx --no-pager"
    
    print_info "檢查進程..."
    remote_exec "ps aux | grep -E 'ghost|nginx|node' | grep -v grep"
}

# 重啟服務
restart_services() {
    print_info "重啟 Ghost 服務..."
    remote_exec "sudo systemctl restart ghost_*"
    
    print_info "重啟 NGINX 服務..."
    remote_exec "sudo systemctl restart nginx"
    
    sleep 5
    print_success "服務重啟完成"
    
    # 檢查服務狀態
    check_status
}

# 查看日誌
view_logs() {
    print_info "查看 Ghost 日誌 (最近 50 行)..."
    remote_exec "sudo journalctl -u ghost_* -n 50 --no-pager"
    
    print_info "查看 NGINX 錯誤日誌..."
    remote_exec "sudo tail -20 /var/log/nginx/error.log"
}

# 更新 Ghost
update_ghost() {
    print_warning "準備更新 Ghost..."
    print_info "當前版本："
    remote_exec "cd $GHOST_DIR && ghost version"
    
    read -p "確定要更新 Ghost 嗎？ (y/N): " confirm
    if [[ $confirm != [yY] ]]; then
        print_info "更新已取消"
        return
    fi
    
    print_info "備份 Ghost..."
    backup_ghost
    
    print_info "執行 Ghost 更新..."
    remote_exec "cd $GHOST_DIR && sudo -u ghostuser ghost update"
    
    print_success "Ghost 更新完成"
    restart_services
}

# 備份數據
backup_ghost() {
    BACKUP_DATE=$(date +%Y%m%d_%H%M%S)
    BACKUP_DIR="/tmp/ghost_backup_$BACKUP_DATE"
    
    print_info "創建 Ghost 備份: $BACKUP_DIR"
    
    remote_exec "
        sudo mkdir -p $BACKUP_DIR
        sudo cp -r $GHOST_DIR/content $BACKUP_DIR/
        sudo cp $GHOST_DIR/config.*.json $BACKUP_DIR/ 2>/dev/null || true
        sudo tar -czf /tmp/ghost_backup_$BACKUP_DATE.tar.gz -C /tmp ghost_backup_$BACKUP_DATE
        sudo chown \$(whoami) /tmp/ghost_backup_$BACKUP_DATE.tar.gz
    "
    
    # 下載備份到本地
    gcloud compute scp $INSTANCE_NAME:/tmp/ghost_backup_$BACKUP_DATE.tar.gz ./ghost_backup_$BACKUP_DATE.tar.gz --zone=$ZONE
    
    print_success "備份完成: ./ghost_backup_$BACKUP_DATE.tar.gz"
    
    # 清理遠程臨時文件
    remote_exec "sudo rm -rf $BACKUP_DIR /tmp/ghost_backup_$BACKUP_DATE.tar.gz"
}

# 清理快取
clean_cache() {
    print_info "清理 Ghost 快取..."
    remote_exec "
        cd $GHOST_DIR
        sudo -u ghostuser ghost stop
        sudo -u ghostuser rm -rf content/data/cache/*
        sudo -u ghostuser ghost start
    "
    print_success "快取清理完成"
}

# 檢查數據庫連接
check_database() {
    print_info "檢查數據庫連接..."
    remote_exec "
        cd $GHOST_DIR
        # 從配置文件中提取數據庫信息
        DB_HOST=\$(grep -o '\"host\":\\s*\"[^\"]*\"' config.production.json | cut -d'\"' -f4)
        DB_USER=\$(grep -o '\"user\":\\s*\"[^\"]*\"' config.production.json | cut -d'\"' -f4)
        DB_NAME=\$(grep -o '\"database\":\\s*\"[^\"]*\"' config.production.json | cut -d'\"' -f4)
        
        echo \"數據庫主機: \$DB_HOST\"
        echo \"數據庫用戶: \$DB_USER\"
        echo \"數據庫名稱: \$DB_NAME\"
        
        # 測試連接
        mysql -h\$DB_HOST -u\$DB_USER -p\$DB_PASSWORD \$DB_NAME -e \"SELECT VERSION();\" 2>/dev/null && echo \"數據庫連接正常\" || echo \"數據庫連接失敗\"
    "
}

# 修復文件權限
fix_permissions() {
    print_info "修復 Ghost 文件權限..."
    remote_exec "
        sudo chown -R ghostuser:ghostuser $GHOST_DIR
        sudo chmod -R 755 $GHOST_DIR
        sudo chmod -R 644 $GHOST_DIR/content/
        sudo chmod -R 755 $GHOST_DIR/content/images/
    "
    print_success "權限修復完成"
}

# 設置 SSL
setup_ssl() {
    print_info "設置 SSL 證書..."
    print_warning "此功能需要有效的域名"
    
    read -p "請輸入域名: " domain
    if [[ -z "$domain" ]]; then
        print_error "域名不能為空"
        return
    fi
    
    remote_exec "
        cd $GHOST_DIR
        sudo -u ghostuser ghost config url https://$domain
        sudo ghost setup ssl --domain $domain
    "
    
    print_success "SSL 設置完成"
}

# 執行測試
run_test() {
    if [[ -f "./test-ghost-site.sh" ]]; then
        print_info "執行網站測試..."
        ./test-ghost-site.sh
    else
        print_error "測試腳本不存在：./test-ghost-site.sh"
    fi
}

# 主程序
case "${1:-help}" in
    "status")
        check_status
        ;;
    "restart")
        restart_services
        ;;
    "logs")
        view_logs
        ;;
    "update")
        update_ghost
        ;;
    "backup")
        backup_ghost
        ;;
    "clean-cache")
        clean_cache
        ;;
    "check-db")
        check_database
        ;;
    "fix-perms")
        fix_permissions
        ;;
    "ssl-setup")
        setup_ssl
        ;;
    "test")
        run_test
        ;;
    "help")
        show_help
        ;;
    *)
        print_error "未知選項: $1"
        show_help
        exit 1
        ;;
esac