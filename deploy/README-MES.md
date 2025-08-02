# MES系统部署到现有服务器指南

本指南说明如何将MES系统添加到已部署OA、ERP、CRM系统的Linux服务器上。

## 🏗️ 架构概览

### 现有服务
- **OA系统**: oa.llszone.com (端口8088)
- **ERP系统**: erp.llszone.com (前端8080, 后端9999)
- **CRM系统**: crm.llszone.com (前端8081, 后端48081)

### 新增MES服务
- **MES系统**: mes.llszone.com (后端8082)
- **RabbitMQ**: 5672 (AMQP), 15672 (管理界面)
- **MinIO**: 9000 (API), 9001 (控制台)

### 共享基础服务
- **MySQL**: 3306 (复用，新增ktg_mes数据库)
- **Redis**: 6379 (复用，使用database 4)
- **Nginx**: 80/443 (新增mes.llszone.com配置)

## 📋 部署前准备

### 1. 构建MES镜像
```bash
# 在MES项目根目录执行
./scripts/build-all.sh

# 构建Docker镜像
docker build -t bikeread2008/mes-backend:1.0.1 -f ./ktg-mes/ktg-admin/Dockerfile ./ktg-mes
docker build -t bikeread2008/mes-frontend:1.0.0 ./ktg-mes-ui

# 推送到仓库
docker push bikeread2008/mes-backend:1.0.0
docker push bikeread2008/mes-frontend:1.0.0
```

### 2. 域名解析
在DNS服务商添加A记录：
```
mes.llszone.com  →  服务器IP地址
```

## 🚀 部署步骤

### 1. 创建数据目录
```bash
cd /path/to/your/deployment
mkdir -p ./data/mes/{logs,upload,rabbitmq,minio}
```

### 2. 更新配置文件
将以下文件覆盖到服务器：
- `docker-compose.linux.yml` (包含MES服务配置)
- `deploy/nginx/conf.d/https.conf` (包含MES nginx配置)
- `init-db.sql` (包含MES数据库配置)

### 3. 重启MySQL服务(初始化MES数据库)
```bash
# 停止MySQL
docker compose -f docker-compose.linux.yml stop mysql

# 重新启动MySQL(会执行init-db.sql)
docker compose -f docker-compose.linux.yml up -d mysql

# 等待MySQL就绪
sleep 30
```

### 4. 启动MES服务
```bash
# 启动所有服务(包括新的MES服务)
docker compose -f docker-compose.linux.yml up -d

# 查看服务状态
docker compose -f docker-compose.linux.yml ps
```

### 5. 申请SSL证书
```bash
# 申请包含MES域名的SSL证书
docker compose -f docker-compose.linux.yml run --rm certbot

# 重新加载nginx配置
docker compose -f docker-compose.linux.yml exec nginx nginx -s reload
```

### 6. 初始化MinIO存储桶
```bash
# 等待MinIO服务启动
sleep 30

# 初始化存储桶
docker exec mes-minio-prod mc alias set local http://localhost:9000 minioadmin minioadmin
docker exec mes-minio-prod mc mb local/lxmes
docker exec mes-minio-prod mc anonymous set public local/lxmes
```

## 🔧 配置说明

### 数据库配置
```yaml
- SPRING_DATASOURCE_URL=jdbc:mysql://mysql:3306/ktg_mes?...
- SPRING_DATASOURCE_USERNAME=mes_user
- SPRING_DATASOURCE_PASSWORD=MES_Prod_Pass_2025
```

### Redis配置
```yaml
- SPRING_REDIS_HOST=redis
- SPRING_REDIS_DATABASE=4  # 使用独立的database 4
- SPRING_REDIS_PASSWORD=Redis_Prod_Pass_2025
```

### RabbitMQ配置
```yaml
- SPRING_RABBITMQ_HOST=mes-rabbitmq
- SPRING_RABBITMQ_USERNAME=mes
- SPRING_RABBITMQ_PASSWORD=MES_MQ_Pass_2025
```

### MinIO配置
```yaml
- MINIO_ENDPOINT=http://mes-minio:9000
- MINIO_BUCKET_NAME=lxmes
```

## 🌐 访问地址

部署完成后，可以通过以下地址访问：

### 生产环境 (HTTPS)
- **MES系统**: https://mes.llszone.com
- **RabbitMQ管理**: http://服务器IP:15672 (mes/MES_MQ_Pass_2025)
- **MinIO控制台**: http://服务器IP:9001 (minioadmin/minioadmin)

### 其他系统 (保持不变)
- **OA系统**: https://oa.llszone.com
- **ERP系统**: https://erp.llszone.com
- **CRM系统**: https://crm.llszone.com

## 📊 服务状态检查

### 查看所有服务状态
```bash
docker compose -f docker-compose.linux.yml ps
```

### 查看特定服务日志
```bash
# MES后端日志
docker compose -f docker-compose.linux.yml logs -f mes-backend

# MES前端日志
docker compose -f docker-compose.linux.yml logs -f mes-frontend

# RabbitMQ日志
docker compose -f docker-compose.linux.yml logs -f mes-rabbitmq

# MinIO日志
docker compose -f docker-compose.linux.yml logs -f mes-minio
```

### 健康检查
```bash
# 检查MES后端健康状态
curl -f http://localhost:8082/actuator/health

# 检查nginx配置
docker compose -f docker-compose.linux.yml exec nginx nginx -t
```

## 🛠️ 故障排查

### 常见问题

1. **端口冲突**
   ```bash
   # 检查端口占用
   netstat -tulpn | grep ':8082\|:5672\|:15672\|:9000\|:9001'
   ```

2. **数据库连接失败**
   ```bash
   # 检查数据库是否创建成功
   docker exec mysql-prod mysql -u root -pmysql_pass_w0rd -e "SHOW DATABASES;"
   
   # 检查用户权限
   docker exec mysql-prod mysql -u root -pmysql_pass_w0rd -e "SELECT User,Host FROM mysql.user WHERE User='mes_user';"
   ```

3. **SSL证书问题**
   ```bash
   # 重新申请证书
   docker compose -f docker-compose.linux.yml run --rm certbot
   
   # 检查证书文件
   ls -la ./data/certbot/etc/live/mes.llszone.com/
   ```

4. **MinIO存储桶问题**
   ```bash
   # 手动创建存储桶
   docker exec mes-minio-prod mc alias set local http://localhost:9000 minioadmin minioadmin
   docker exec mes-minio-prod mc mb local/lxmes
   docker exec mes-minio-prod mc anonymous set public local/lxmes
   ```

## 📈 性能监控

### 资源配置
```yaml
# MES后端: 2G内存, 1.2CPU
# MES前端: 256M内存, 0.3CPU  
# RabbitMQ: 512M内存, 0.5CPU
# MinIO: 512M内存, 0.5CPU
```

### 监控命令
```bash
# 查看容器资源使用情况
docker stats

# 查看磁盘使用情况  
df -h ./data/mes/
```

## 🔒 安全配置

### 防火墙设置
```bash
# 开放必要端口
ufw allow 5672/tcp   # RabbitMQ AMQP
ufw allow 15672/tcp  # RabbitMQ管理界面
ufw allow 9000/tcp   # MinIO API
ufw allow 9001/tcp   # MinIO控制台
```

### 密码策略
- 数据库密码: `MES_Prod_Pass_2025`
- Redis密码: `Redis_Prod_Pass_2025` (复用)
- RabbitMQ密码: `MES_MQ_Pass_2025`
- MinIO密码: `minioadmin` (建议生产环境修改)

## 📞 技术支持

如遇到问题，请检查：
1. 服务状态: `docker compose ps`
2. 服务日志: `docker compose logs [service_name]`
3. 网络连通性: `docker network ls` 和 `docker network inspect business-network`
4. 资源使用: `docker stats`

---

**注意**: 本部署配置为高可用生产环境设计，包含完整的HTTPS、健康检查、资源限制等生产级特性。 