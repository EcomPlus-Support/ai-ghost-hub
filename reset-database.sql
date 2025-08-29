-- Ghost 數據庫完全重構腳本
-- 這將徹底解決 migration lock 問題

-- 1. 備份當前數據庫（如果需要）
-- CREATE DATABASE ghost_blog_backup AS (SELECT * FROM ghost_blog);

-- 2. 完全刪除現有數據庫
DROP DATABASE IF EXISTS ghost_blog;

-- 3. 重新創建全新數據庫
CREATE DATABASE ghost_blog CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- 4. 重新授權用戶（確保權限正確）
DROP USER IF EXISTS 'ghost_user'@'%';
CREATE USER 'ghost_user'@'%' IDENTIFIED BY 'GhostUser2024!';
GRANT ALL PRIVILEGES ON ghost_blog.* TO 'ghost_user'@'%';
FLUSH PRIVILEGES;

-- 5. 驗證數據庫狀態
USE ghost_blog;
SHOW TABLES;  -- 應該顯示 Empty set

SELECT 'Database reset completed successfully' AS status;