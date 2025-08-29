const mysql = require('mysql2/promise');

async function diagnoseMaintenance() {
    try {
        const connection = await mysql.createConnection({
            host: '35.223.234.34',
            user: 'ghost_user',
            password: 'GhostUser2024!',
            database: 'ghost_blog'
        });
        
        console.log('🔍 診斷維護模式原因...\n');
        
        // 1. 檢查遷移鎖定狀態
        console.log('1️⃣ 檢查遷移鎖定狀態:');
        const [locks] = await connection.execute('SELECT * FROM migrations_lock');
        if (locks.length > 0) {
            console.log('🔒 發現遷移鎖定:', locks);
            console.log('   - 鎖定時間:', locks[0].acquired_at);
            console.log('   - 釋放時間:', locks[0].released_at);
        } else {
            console.log('✅ 沒有遷移鎖定');
        }
        
        // 2. 檢查遷移狀態
        console.log('\n2️⃣ 檢查遷移狀態:');
        const [migrations] = await connection.execute('SELECT * FROM migrations ORDER BY id DESC LIMIT 5');
        console.log('📋 最近的遷移記錄:');
        migrations.forEach(m => {
            console.log(`   - ${m.name} (${m.version})`);
        });
        
        // 3. 檢查關鍵數據表
        console.log('\n3️⃣ 檢查關鍵數據表:');
        const tables = ['settings', 'users', 'roles', 'permissions'];
        for (let table of tables) {
            try {
                const [rows] = await connection.execute(`SELECT COUNT(*) as count FROM ${table}`);
                console.log(`   - ${table}: ${rows[0].count} 條記錄`);
            } catch (err) {
                console.log(`   - ${table}: ❌ 錯誤 - ${err.message}`);
            }
        }
        
        // 4. 檢查是否存在必要的初始數據
        console.log('\n4️⃣ 檢查初始設置數據:');
        const [settingsCount] = await connection.execute("SELECT COUNT(*) as count FROM settings WHERE key = 'db_hash'");
        if (settingsCount[0].count === 0) {
            console.log('❌ 缺少必要的 db_hash 設置 - Ghost 可能需要完整初始化');
        } else {
            console.log('✅ 存在 db_hash 設置');
        }
        
        // 5. 檢查用戶表
        console.log('\n5️⃣ 檢查用戶數據:');
        const [userCount] = await connection.execute('SELECT COUNT(*) as count FROM users');
        if (userCount[0].count === 0) {
            console.log('❌ 沒有用戶數據 - Ghost 需要初始設置');
        } else {
            console.log('✅ 存在用戶數據');
        }
        
        await connection.end();
        
    } catch (error) {
        console.error('❌ 診斷過程中出現錯誤:', error.message);
    }
}

diagnoseMaintenance();