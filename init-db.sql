-- 业务系统数据库初始化脚本
-- 包含OA、ERP、CRM、MES系统的数据库和用户配置

-- 创建OA系统数据库和用户
CREATE DATABASE IF NOT EXISTS `oasys` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'oa_user'@'%' IDENTIFIED BY 'OA_Prod_Pass_2025';
GRANT ALL PRIVILEGES ON `oasys`.* TO 'oa_user'@'%';

-- 创建ERP系统数据库和用户
CREATE DATABASE IF NOT EXISTS `jsh_erp` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'erp_user'@'%' IDENTIFIED BY 'ERP_Prod_Pass_2025';
GRANT ALL PRIVILEGES ON `jsh_erp`.* TO 'erp_user'@'%';

-- 创建CRM系统数据库和用户
CREATE DATABASE IF NOT EXISTS `yshop_crm` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'crm_user'@'%' IDENTIFIED BY 'CRM_Prod_Pass_2025';
GRANT ALL PRIVILEGES ON `yshop_crm`.* TO 'crm_user'@'%';

-- 创建MES系统数据库和用户
CREATE DATABASE IF NOT EXISTS `ktg_mes` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'mes_user'@'%' IDENTIFIED BY 'MES_Prod_Pass_2025';
GRANT ALL PRIVILEGES ON `ktg_mes`.* TO 'mes_user'@'%';

-- 刷新权限
FLUSH PRIVILEGES;

-- 显示创建的数据库
SHOW DATABASES;

-- 显示创建的用户
SELECT User, Host FROM mysql.user WHERE User IN ('oa_user', 'erp_user', 'crm_user', 'mes_user'); 