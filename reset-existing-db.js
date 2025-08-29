const mysql = require('mysql2/promise');

async function resetDatabase() {
    console.log('🔄 完全重置現有數據庫...');
    
    const connection = await mysql.createConnection({
        host: '35.223.234.34',  // 使用現有的 ghost-blog 實例
        user: 'ghost_user',
        password: 'GhostUser2024!',
        database: 'ghost_blog',
        multipleStatements: true
    });

    try {
        // 1. 獲取所有表名
        const [tables] = await connection.execute(`
            SELECT TABLE_NAME 
            FROM information_schema.TABLES 
            WHERE TABLE_SCHEMA = 'ghost_blog'
        `);
        
        console.log(`📊 找到 ${tables.length} 個表需要刪除`);
        
        // 2. 禁用外鍵約束
        await connection.execute('SET FOREIGN_KEY_CHECKS = 0');
        
        // 3. 刪除所有表
        for (let table of tables) {
            const tableName = table.TABLE_NAME;
            console.log(`🗑️  刪除表: ${tableName}`);
            await connection.execute(`DROP TABLE IF EXISTS \`${tableName}\``);
        }
        
        // 4. 恢復外鍵約束
        await connection.execute('SET FOREIGN_KEY_CHECKS = 1');
        
        // 5. 驗證數據庫是空的
        const [checkTables] = await connection.execute(`
            SELECT COUNT(*) as count 
            FROM information_schema.TABLES 
            WHERE TABLE_SCHEMA = 'ghost_blog'
        `);
        
        if (checkTables[0].count === 0) {
            console.log('✅ 數據庫已完全清空！');
            console.log('📝 連接資訊:');
            console.log('   Host: 35.223.234.34');
            console.log('   Database: ghost_blog');
            console.log('   User: ghost_user');
            console.log('   Password: GhostUser2024!');
        } else {
            console.log('❌ 仍有表存在，清理失敗');
        }
        
    } catch (error) {
        console.error('❌ 重置失敗:', error.message);
    } finally {
        await connection.end();
    }
}

resetDatabase();