const mysql = require('mysql2/promise');
const crypto = require('crypto');

function generateObjectId() {
    return crypto.randomBytes(12).toString('hex');
}

async function createSimpleAdmin() {
    const connection = await mysql.createConnection({
        host: '35.223.234.34',
        user: 'ghost_user',
        password: 'GhostUser2024!',
        database: 'ghost_blog'
    });

    try {
        console.log('👤 創建簡化管理員用戶...\n');
        
        // 檢查是否已有用戶
        const [userCheck] = await connection.execute('SELECT COUNT(*) as count FROM users');
        if (userCheck[0].count > 0) {
            console.log('✅ 已存在用戶，跳過創建');
            return;
        }
        
        const now = new Date().toISOString().slice(0, 19).replace('T', ' ');
        const userId = generateObjectId();
        
        // 創建最基本的管理員用戶 (僅必需字段)
        await connection.execute(`
            INSERT INTO users (
                id, name, slug, password, email, status, 
                visibility, created_at, updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        `, [
            userId,
            'Ghost Admin',
            'ghost-admin', 
            '$2a$10$dummy.hash.for.now.please.change.later',
            'admin@example.com',
            'active',
            'public',
            now,
            now
        ]);
        
        console.log('✅ 已創建基本管理員用戶');
        
        // 獲取 Owner 角色 ID
        const [roles] = await connection.execute("SELECT id FROM roles WHERE name = 'Owner'");
        if (roles.length > 0) {
            await connection.execute(
                'INSERT INTO roles_users (id, role_id, user_id) VALUES (?, ?, ?)',
                [generateObjectId(), roles[0].id, userId]
            );
            console.log('👑 已分配 Owner 角色');
        }
        
        // 標記設置完成
        await connection.execute(`
            INSERT INTO settings (id, \`group\`, \`key\`, value, type, flags, created_at, updated_at) 
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE value = ?
        `, [
            generateObjectId(),
            'core',
            'setup_completed',
            'true',
            'boolean',
            null,
            now,
            now,
            'true'
        ]);
        
        console.log('🎉 Ghost 設置標記為完成！');
        console.log('📧 管理員 Email: admin@example.com');
        console.log('⚠️  請在首次登錄時設置密碼');
        
    } catch (error) {
        console.error('❌ 創建用戶失敗:', error.message);
        throw error;
    } finally {
        await connection.end();
    }
}

createSimpleAdmin().catch(console.error);