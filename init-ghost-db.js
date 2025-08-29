const mysql = require('mysql2/promise');
const crypto = require('crypto');

// Ghost 使用的 ID 生成函數 (24字符ObjectID格式)
function generateObjectId() {
    return crypto.randomBytes(12).toString('hex');
}

async function initializeGhostDatabase() {
    const connection = await mysql.createConnection({
        host: '35.223.234.34',
        user: 'ghost_user',
        password: 'GhostUser2024!',
        database: 'ghost_blog'
    });

    try {
        console.log('🚀 開始 Ghost 數據庫完整初始化...\n');

        // 1. 檢查是否已經初始化
        const [settingsCheck] = await connection.execute("SELECT COUNT(*) as count FROM settings");
        if (settingsCheck[0].count > 0) {
            console.log('✅ 數據庫已經初始化，跳過...');
            return;
        }

        console.log('📝 插入基本設置數據...');
        
        const now = new Date().toISOString().slice(0, 19).replace('T', ' ');
        
        // 2. 插入必要的系統設置 (根據實際表結構)
        const basicSettings = [
            [generateObjectId(), 'core', 'db_hash', crypto.randomBytes(16).toString('hex'), 'string', null, now, now],
            [generateObjectId(), 'core', 'next_update_check', Date.now().toString(), 'number', null, now, now],
            [generateObjectId(), 'core', 'database_version', '006.000.005', 'string', null, now, now],
            [generateObjectId(), 'blog', 'title', 'Ghost Blog', 'string', null, now, now],
            [generateObjectId(), 'blog', 'description', 'The professional publishing platform', 'string', null, now, now],
            [generateObjectId(), 'blog', 'logo', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'cover_image', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'icon', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'accent_color', '#15171A', 'string', null, now, now],
            [generateObjectId(), 'blog', 'locale', 'en', 'string', null, now, now],
            [generateObjectId(), 'blog', 'timezone', 'UTC', 'string', null, now, now],
            [generateObjectId(), 'blog', 'codeinjection_head', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'codeinjection_foot', '', 'string', null, now, now],
            [generateObjectId(), 'social', 'facebook', '', 'string', null, now, now],
            [generateObjectId(), 'social', 'twitter', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'navigation', '[{"label":"Home","url":"/"}]', 'array', null, now, now],
            [generateObjectId(), 'blog', 'secondary_navigation', '[]', 'array', null, now, now],
            [generateObjectId(), 'blog', 'meta_title', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'meta_description', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'og_image', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'og_title', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'og_description', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'twitter_image', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'twitter_title', '', 'string', null, now, now],
            [generateObjectId(), 'blog', 'twitter_description', '', 'string', null, now, now],
            [generateObjectId(), 'theme', 'active_theme', 'casper', 'string', null, now, now],
            [generateObjectId(), 'private', 'is_private', 'false', 'boolean', null, now, now],
            [generateObjectId(), 'private', 'password', '', 'string', null, now, now],
            [generateObjectId(), 'private', 'public_hash', crypto.randomBytes(8).toString('hex'), 'string', null, now, now]
        ];

        for (let setting of basicSettings) {
            await connection.execute(
                'INSERT INTO settings (id, `group`, `key`, value, type, flags, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
                setting
            );
        }

        console.log('👤 插入基本角色數據...');
        
        // 3. 插入角色數據
        const roles = [
            [generateObjectId(), 'Administrator', 'Administrators', now, now],
            [generateObjectId(), 'Editor', 'Editors', now, now], 
            [generateObjectId(), 'Author', 'Authors', now, now],
            [generateObjectId(), 'Contributor', 'Contributors', now, now],
            [generateObjectId(), 'Owner', 'Blog Owner', now, now]
        ];

        const roleIds = [];
        for (let role of roles) {
            roleIds.push(role[0]);
            await connection.execute(
                'INSERT INTO roles (id, name, description, created_at, updated_at) VALUES (?, ?, ?, ?, ?)',
                role
            );
        }

        console.log('🔐 插入基本權限數據...');
        
        // 4. 插入基本權限
        const permissions = [
            [generateObjectId(), 'Export database', 'db', 'exportContent', now, now],
            [generateObjectId(), 'Import database', 'db', 'importContent', now, now],
            [generateObjectId(), 'Delete all content', 'db', 'deleteAllContent', now, now],
            [generateObjectId(), 'Send mail', 'mail', 'send', now, now],
            [generateObjectId(), 'Browse notifications', 'notification', 'browse', now, now],
            [generateObjectId(), 'Add notifications', 'notification', 'add', now, now],
            [generateObjectId(), 'Delete notifications', 'notification', 'destroy', now, now],
            [generateObjectId(), 'Browse posts', 'post', 'browse', now, now],
            [generateObjectId(), 'Read posts', 'post', 'read', now, now],
            [generateObjectId(), 'Edit posts', 'post', 'edit', now, now],
            [generateObjectId(), 'Add posts', 'post', 'add', now, now],
            [generateObjectId(), 'Delete posts', 'post', 'destroy', now, now],
            [generateObjectId(), 'Browse settings', 'setting', 'browse', now, now],
            [generateObjectId(), 'Edit settings', 'setting', 'edit', now, now]
        ];

        const permissionIds = [];
        for (let permission of permissions) {
            permissionIds.push(permission[0]);
            await connection.execute(
                'INSERT INTO permissions (id, name, object_type, action_type, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
                permission
            );
        }

        console.log('🔗 設置角色權限關聯...');
        
        // 5. 設置Owner角色的權限關聯
        const ownerRoleId = roleIds[4]; // Owner role
        for (let i = 0; i < permissionIds.length; i++) {
            await connection.execute(
                'INSERT INTO permissions_roles (id, role_id, permission_id) VALUES (?, ?, ?)',
                [generateObjectId(), ownerRoleId, permissionIds[i]]
            );
        }

        // 6. 更新遷移記錄
        await connection.execute(
            "INSERT INTO migrations (name, version, currentVersion) VALUES ('2-initialize-data.js', '006.000.005', '006.000.005') ON DUPLICATE KEY UPDATE version = '006.000.005'"
        );

        console.log('✅ Ghost 數據庫初始化完成！');
        console.log('📊 數據統計:');
        
        // 驗證初始化結果
        const tables = ['settings', 'roles', 'permissions', 'permissions_roles'];
        for (let table of tables) {
            const [result] = await connection.execute(`SELECT COUNT(*) as count FROM ${table}`);
            console.log(`   - ${table}: ${result[0].count} 條記錄`);
        }

    } catch (error) {
        console.error('❌ 初始化失敗:', error.message);
        throw error;
    } finally {
        await connection.end();
    }
}

// 如果直接運行此腳本
if (require.main === module) {
    initializeGhostDatabase().catch(console.error);
}

module.exports = initializeGhostDatabase;