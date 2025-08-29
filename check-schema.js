const mysql = require('mysql2/promise');

async function checkTableSchema() {
    const connection = await mysql.createConnection({
        host: '35.223.234.34',
        user: 'ghost_user',
        password: 'GhostUser2024!',
        database: 'ghost_blog'
    });

    try {
        console.log('🔍 檢查數據庫表結構...\n');
        
        const tables = ['settings', 'roles', 'permissions', 'permissions_roles'];
        
        for (let table of tables) {
            console.log(`📋 ${table} 表結構:`);
            const [columns] = await connection.execute(`DESCRIBE ${table}`);
            columns.forEach(col => {
                console.log(`   - ${col.Field} (${col.Type}) ${col.Null === 'NO' ? 'NOT NULL' : ''} ${col.Key ? col.Key : ''} ${col.Default ? `DEFAULT ${col.Default}` : ''}`);
            });
            console.log('');
        }
        
    } catch (error) {
        console.error('❌ 檢查表結構失敗:', error.message);
    } finally {
        await connection.end();
    }
}

checkTableSchema();