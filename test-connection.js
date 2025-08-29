const mysql = require('mysql2/promise');

async function testConnection() {
    try {
        const connection = await mysql.createConnection({
            host: '35.223.234.34',
            user: 'ghost_user', 
            password: 'GhostUser2024!',
            database: 'ghost_blog'
        });
        
        console.log('✅ Database connection successful');
        
        // Check if tables exist
        const [tables] = await connection.execute('SHOW TABLES');
        console.log(`📊 Found ${tables.length} tables in database`);
        
        if (tables.length > 0) {
            console.log('📋 Tables:', tables.map(t => Object.values(t)[0]).join(', '));
        }
        
        await connection.end();
    } catch (error) {
        console.error('❌ Database connection failed:', error.message);
    }
}

testConnection();