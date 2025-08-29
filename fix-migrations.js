const mysql = require('mysql2/promise');

async function fixMigrations() {
    const connection = await mysql.createConnection({
        host: '35.223.234.34',
        user: 'ghost_user',
        password: 'GhostUser2024!',
        database: 'ghost_blog'
    });

    try {
        console.log('🔧 修復遷移記錄版本格式...\n');
        
        // 統一遷移版本格式為 Ghost 6.0.5 的標準格式
        await connection.execute(
            "UPDATE migrations SET version = '006.000.005', currentVersion = '006.000.005' WHERE name = '1-create-tables.js'"
        );
        
        console.log('✅ 已更新 1-create-tables.js 的版本格式');
        
        // 清理任何可能的鎖定
        await connection.execute('DELETE FROM migrations_lock');
        console.log('🔓 已清理遷移鎖定');
        
        // 驗證修復結果
        console.log('\n📋 修復後的遷移記錄:');
        const [migrations] = await connection.execute('SELECT * FROM migrations ORDER BY id');
        migrations.forEach(m => {
            console.log(`   - ${m.name} (版本: ${m.version}, 當前: ${m.currentVersion})`);
        });
        
    } catch (error) {
        console.error('❌ 修復失敗:', error.message);
    } finally {
        await connection.end();
    }
}

fixMigrations();