const mysql = require('mysql2/promise');

async function checkLocks() {
    try {
        const connection = await mysql.createConnection({
            host: '35.223.234.34',
            user: 'ghost_user',
            password: 'GhostUser2024!', 
            database: 'ghost_blog'
        });
        
        console.log('🔍 Checking for migration locks...');
        
        const [locks] = await connection.execute('SELECT * FROM migrations_lock');
        if (locks.length > 0) {
            console.log('🔒 Found migration locks:', locks);
            
            // Clear the locks
            await connection.execute('DELETE FROM migrations_lock');
            console.log('✅ Migration locks cleared');
        } else {
            console.log('✅ No migration locks found');
        }
        
        // Check recent migrations
        const [migrations] = await connection.execute('SELECT * FROM migrations ORDER BY id DESC LIMIT 5');
        console.log('📋 Recent migrations:', migrations.map(m => m.name));
        
        await connection.end();
    } catch (error) {
        console.error('❌ Error checking locks:', error.message);
    }
}

checkLocks();