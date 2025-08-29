const mysql = require('mysql2/promise');

async function forceUnlock() {
    const conn = await mysql.createConnection({
        host: '35.223.234.34',
        user: 'ghost_user',
        password: 'GhostUser2024!',
        database: 'ghost_blog'
    });
    
    try {
        // 持續清除鎖定
        setInterval(async () => {
            try {
                await conn.execute('DELETE FROM migrations_lock');
                await conn.execute('UPDATE migrations_lock SET locked = 0 WHERE lock_key = "km01"');
                console.log('🔓 鎖定已清除');
            } catch (e) {
                // 忽略錯誤
            }
        }, 1000);
        
        console.log('🔄 持續清理鎖定中...');
    } catch (error) {
        console.error('錯誤:', error);
    }
}

forceUnlock();