# MES系统Docker本地开发环境

## 概述

本配置文件专为MES系统本地开发和测试环境设计，包含以下服务：

- **MySQL 5.7** - 数据库服务
- **Redis 6** - 缓存服务
- **RabbitMQ 3.11** - 消息队列服务
- **MinIO** - 对象存储服务
- **MES Backend** - Spring Boot后端服务
- **MES Frontend** - Vue.js前端服务

## 快速启动

### 1. 环境要求

- Docker & Docker Compose
- 可用端口：3306(MySQL)、6379(Redis)、5672/15672(RabbitMQ)、9000/9001(MinIO)、8082(后端)、80(前端)

### 2. 构建并启动服务

```bash
# 启动所有服务
docker-compose -f docker-compose.mes-local.yml up -d

# 查看服务状态
docker-compose -f docker-compose.mes-local.yml ps

# 查看服务日志
docker-compose -f docker-compose.mes-local.yml logs -f mes-backend
```

### 3. 停止服务

```bash
# 停止所有服务
docker-compose -f docker-compose.mes-local.yml down

# 停止并删除数据卷（注意：会丢失数据）
docker-compose -f docker-compose.mes-local.yml down -v
```

## 服务配置

### 数据库配置

- **地址**: localhost:3306
- **数据库**: ktg_mes
- **用户名**: mes_user  
- **密码**: MES_Prod_Pass_2025
- **Root密码**: mysql_pass_w0rd

### Redis配置

- **地址**: localhost:6379
- **密码**: 123456
- **数据库**: 4

### RabbitMQ配置

- **地址**: localhost:5672
- **管理界面**: http://localhost:15672
- **用户名**: mes
- **密码**: mes
- **虚拟主机**: /

### MinIO配置

- **API地址**: http://localhost:9000
- **控制台**: http://localhost:9001
- **用户名**: minioadmin
- **密码**: minioadmin
- **存储桶**: lx-mes

### 应用访问

- **前端界面**: http://localhost
- **后端API**: http://localhost:8082
- **Swagger文档**: http://localhost:8082/swagger-ui/ (默认禁用)
- **Druid监控**: http://localhost:8082/druid/ (用户名:ruoyi, 密码:123456)
- **RabbitMQ管理**: http://localhost:15672 (用户名:mes, 密码:mes)
- **MinIO控制台**: http://localhost:9001 (用户名:minioadmin, 密码:minioadmin)

## 开发说明

### 后端开发

1. 后端代码修改后需要重新构建镜像：
```bash
docker-compose -f docker-compose.mes-local.yml build mes-backend
docker-compose -f docker-compose.mes-local.yml up -d mes-backend
```

2. 查看后端日志：
```bash
docker-compose -f docker-compose.mes-local.yml logs -f mes-backend
```

### 前端开发

1. 前端代码修改后需要重新构建镜像：
```bash
docker-compose -f docker-compose.mes-local.yml build mes-frontend  
docker-compose -f docker-compose.mes-local.yml up -d mes-frontend
```

### 数据库管理

1. 连接数据库：
```bash
docker exec -it mes-mysql-local mysql -u mes_user -p ktg_mes
```

2. 数据库初始化脚本位置：
   - `ktg-mes/sql/ry_20210908.sql` - 主要数据结构和基础数据
   - `ktg-mes/sql/quartz.sql` - 定时任务相关表

### RabbitMQ管理

1. 访问管理界面：http://localhost:15672
2. 查看队列状态：
```bash
docker exec -it mes-rabbitmq-local rabbitmq-diagnostics status
```

### MinIO管理

1. 访问控制台：http://localhost:9001
2. 通过MinIO Client (mc)：
```bash
# 安装mc客户端后
mc config host add local http://localhost:9000 minioadmin minioadmin
mc ls local
```

3. 创建存储桶（首次启动时）：
```bash
docker exec -it mes-minio-local mc mb /data/lx-mes
```

## 环境变量配置

后端服务支持以下环境变量：

| 变量名 | 默认值 | 说明 |
|--------|--------|------|
| DB_HOST | localhost | 数据库主机 |
| DB_PORT | 3306 | 数据库端口 |
| DB_NAME | ktg_mes | 数据库名 |
| DB_USERNAME | root | 数据库用户名 |
| DB_PASSWORD | 123456 | 数据库密码 |
| REDIS_HOST | localhost | Redis主机 |
| REDIS_PORT | 6379 | Redis端口 |
| REDIS_PASSWORD | 123456 | Redis密码 |
| REDIS_DATABASE | 4 | Redis数据库索引 |
| RABBITMQ_ENABLED | false | 是否启用RabbitMQ |
| RABBITMQ_HOST | localhost | RabbitMQ主机 |
| RABBITMQ_PORT | 5672 | RabbitMQ端口 |
| RABBITMQ_USERNAME | mes | RabbitMQ用户名 |
| RABBITMQ_PASSWORD | mes | RabbitMQ密码 |
| RABBITMQ_VHOST | / | RabbitMQ虚拟主机 |
| MINIO_URL | http://localhost:9000 | MinIO访问地址 |
| MINIO_ACCESS_KEY | minioadmin | MinIO访问密钥 |
| MINIO_SECRET_KEY | minioadmin | MinIO秘密密钥 |
| MINIO_BUCKET_NAME | lx-mes | MinIO存储桶名称 |

## 故障排除

### 常见问题

1. **端口冲突**
   - 检查本地3306、6379、5672、15672、9000、9001、8082、80端口是否被占用
   - 修改docker-compose文件中的端口映射

2. **数据库连接失败**
   - 确认MySQL容器已启动且健康检查通过
   - 检查数据库用户权限配置

3. **后端启动失败**
   - 查看后端日志排查具体错误
   - 确认依赖的MySQL和Redis服务已正常启动

4. **前端访问404**
   - 确认前端容器已启动
   - 检查nginx配置是否正确

### 重置环境

如需完全重置开发环境：

```bash
# 停止所有服务并删除数据
docker-compose -f docker-compose.mes-local.yml down -v

# 删除镜像（可选）
docker rmi bikeread2008/mes-backend:1.0.0-local
docker rmi bikeread2008/mes-frontend:1.0.0-local

# 重新构建并启动
docker-compose -f docker-compose.mes-local.yml up -d --build
```

## 特殊配置说明

### 启用/禁用服务

1. **RabbitMQ**：在docker-compose中默认启用（`RABBITMQ_ENABLED=true`），如需禁用可设置为`false`
2. **Swagger**：在application.yml中默认禁用（`enabled: false`），如需启用可设置为`true`
3. **MinIO**：默认创建`lx-mes`存储桶，可通过环境变量修改

### 端口说明

- **后端端口**：从8080改为8082，避免与其他服务冲突
- **Redis数据库**：使用数据库4而非默认的0

## 注意事项

1. 首次启动可能需要较长时间下载镜像和初始化数据库
2. 数据持久化在Docker数据卷中，重启容器数据不会丢失
3. 生产环境请修改默认密码和安全配置
4. 开发时建议定期备份数据库数据
5. RabbitMQ和MinIO在本地开发环境中默认启用，生产环境请按需配置 