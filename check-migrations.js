const mysql = require('mysql2/promise');

async function checkMigrations() {
    const connection = await mysql.createConnection({
        host: '35.223.234.34',
        user: 'ghost_user',
        password: 'GhostUser2024!',
        database: 'ghost_blog'
    });

    try {
        console.log('🔍 檢查遷移狀態...\n');
        
        // 檢查遷移表
        const [migrations] = await connection.execute('SELECT * FROM migrations ORDER BY id');
        console.log('📋 遷移記錄:');
        migrations.forEach(m => {
            console.log(`   - ${m.name} (版本: ${m.version}, 當前: ${m.currentVersion})`);
        });
        
        // 檢查遷移鎖定
        console.log('\n🔒 遷移鎖定狀態:');
        const [locks] = await connection.execute('SELECT * FROM migrations_lock');
        if (locks.length > 0) {
            console.log('   有鎖定:', locks);
        } else {
            console.log('   無鎖定');
        }
        
        // 檢查數據庫狀態
        console.log('\n📊 數據完整性:');
        const tables = ['settings', 'users', 'roles', 'permissions'];
        for (let table of tables) {
            const [result] = await connection.execute(`SELECT COUNT(*) as count FROM ${table}`);
            console.log(`   - ${table}: ${result[0].count} 條記錄`);
        }
        
        // 檢查是否有 Ghost 期望的核心遷移
        console.log('\n🎯 檢查 Ghost 核心遷移狀態:');
        const [coreCheck] = await connection.execute("SELECT COUNT(*) as count FROM migrations WHERE name LIKE '%-create-tables.js'");
        console.log(`   - 創建表遷移: ${coreCheck[0].count} 條`);
        
        const [dataCheck] = await connection.execute("SELECT COUNT(*) as count FROM migrations WHERE name LIKE '%init%' OR name LIKE '%data%'");
        console.log(`   - 數據初始化遷移: ${dataCheck[0].count} 條`);
        
    } catch (error) {
        console.error('❌ 檢查失敗:', error.message);
    } finally {
        await connection.end();
    }
}

checkMigrations();