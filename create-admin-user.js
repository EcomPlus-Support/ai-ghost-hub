const mysql = require('mysql2/promise');
const crypto = require('crypto');
const bcrypt = require('bcryptjs');

// Ghost 使用的 ID 生成函數
function generateObjectId() {
    return crypto.randomBytes(12).toString('hex');
}

async function createAdminUser() {
    const connection = await mysql.createConnection({
        host: '35.223.234.34',
        user: 'ghost_user',
        password: 'GhostUser2024!',
        database: 'ghost_blog'
    });

    try {
        console.log('👤 創建管理員用戶...\n');
        
        // 檢查是否已有用戶
        const [userCheck] = await connection.execute('SELECT COUNT(*) as count FROM users');
        if (userCheck[0].count > 0) {
            console.log('✅ 已存在用戶，跳過創建');
            return;
        }
        
        const now = new Date().toISOString().slice(0, 19).replace('T', ' ');
        const userId = generateObjectId();
        const ownerRoleId = await getOwnerRoleId(connection);
        
        // 創建管理員用戶
        const adminUser = [
            userId,                                    // id
            'Admin User',                              // name
            'admin@example.com',                       // email
            'active',                                  // status
            bcrypt.hashSync('AdminPassword123!', 10), // password (hashed)
            generateObjectId(),                        // slug (用戶 URL slug)
            '',                                        // profile_image
            '',                                        // cover_image
            '',                                        // bio
            '',                                        // website
            '',                                        // location
            '',                                        // facebook
            '',                                        // twitter
            '',                                        // accessibility
            'en',                                      // locale
            '',                                        // tour
            now,                                       // created_at
            userId,                                    // created_by
            now,                                       // updated_at
            userId                                     // updated_by
        ];
        
        await connection.execute(`
            INSERT INTO users (
                id, name, email, status, password, slug, profile_image, cover_image,
                bio, website, location, facebook, twitter, accessibility, locale, tour,
                created_at, created_by, updated_at, updated_by
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `, adminUser);
        
        console.log('✅ 已創建管理員用戶');
        console.log('📧 Email: admin@example.com');
        console.log('🔐 Password: AdminPassword123!');
        
        // 分配 Owner 角色給用戶
        if (ownerRoleId) {
            await connection.execute(
                'INSERT INTO roles_users (id, role_id, user_id) VALUES (?, ?, ?)',
                [generateObjectId(), ownerRoleId, userId]
            );
            console.log('👑 已分配 Owner 角色');
        }
        
        // 更新一些必要的設置
        await connection.execute(
            "UPDATE settings SET value = 'false' WHERE `key` = 'is_private'"
        );
        
        await connection.execute(
            "INSERT INTO settings (id, `group`, `key`, value, type, flags, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE value = ?",
            [generateObjectId(), 'core', 'setup_completed', 'true', 'boolean', null, now, now, 'true']
        );
        
        console.log('⚙️ 已更新基本設置');
        console.log('🎉 Ghost 初始設置完成！');
        
    } catch (error) {
        console.error('❌ 創建用戶失敗:', error.message);
        throw error;
    } finally {
        await connection.end();
    }
}

async function getOwnerRoleId(connection) {
    try {
        const [roles] = await connection.execute("SELECT id FROM roles WHERE name = 'Owner'");
        return roles.length > 0 ? roles[0].id : null;
    } catch (error) {
        console.error('獲取 Owner 角色 ID 失敗:', error.message);
        return null;
    }
}

// 如果直接運行此腳本
if (require.main === module) {
    createAdminUser().catch(console.error);
}

module.exports = createAdminUser;