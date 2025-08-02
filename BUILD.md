# MES 系统构建指南

本文档介绍如何构建和部署 MES 系统，包括前端和后端项目。

## 🏗️ 构建架构

系统采用**分离式构建**架构：
- **构建阶段**：在 Docker 外部完成（更快、更灵活）
- **打包阶段**：在 Docker 内部完成（标准化部署）

## 📋 环境要求

### 开发环境
- **Node.js**: 16.x+ （用于前端构建）
- **npm**: 7.x+
- **Java**: JDK 8+ （用于后端构建）
- **Maven**: 3.6+
- **Docker**: 20.x+
- **Docker Compose**: 1.29+

### 检查环境
```bash
# 检查 Node.js 和 npm
node --version
npm --version

# 检查 Java 和 Maven
java -version
mvn --version

# 检查 Docker
docker --version
docker-compose --version
```

## 🚀 快速开始

### 方法一：一键构建（推荐）
```bash
# 构建前端 + 后端
./scripts/build-all.sh

# 构建并启动容器
docker-compose -f docker-compose.mes-local.yml up --build
```

### 方法二：分步构建
```bash
# 1. 构建后端
./scripts/build-backend.sh

# 2. 构建前端
./scripts/build-frontend.sh

# 3. 构建并启动容器
docker-compose -f docker-compose.mes-local.yml up --build
```

## 📁 构建产物

### 前端构建产物
- **位置**: `ktg-mes-ui/dist/`
- **内容**: 静态文件（HTML、CSS、JS、图片等）
- **用途**: 被复制到 nginx 容器中提供服务

### 后端构建产物
- **位置**: `ktg-mes/ktg-admin/target/ktg-admin.jar`
- **内容**: 可执行的 Spring Boot JAR 文件
- **用途**: 被复制到 JRE 容器中运行

## 🔧 构建脚本说明

### build-frontend.sh
- 检查 Node.js 和 npm 环境
- 安装前端依赖
- 执行生产构建
- 输出构建结果到 `dist/` 目录

### build-backend.sh
- 检查 Java 和 Maven 环境
- 清理旧的构建文件
- 执行 Maven 打包（跳过测试）
- 输出 JAR 文件到 `target/` 目录

### build-all.sh
- 按顺序执行后端和前端构建
- 显示构建进度和结果
- 提供下一步操作提示

## 🐳 Docker 配置

### Dockerfile 特点
- **单阶段构建**: 不在 Docker 内部进行编译
- **体积更小**: 运行时镜像更精简
- **构建更快**: 避免重复下载依赖

### 前端 Dockerfile
```dockerfile
FROM nginx:alpine
# 直接复制预构建的 dist/ 目录
COPY dist/ /usr/share/nginx/html/
```

### 后端 Dockerfile
```dockerfile
FROM openjdk:8-jre-alpine
# 直接复制预构建的 JAR 文件
COPY ktg-admin/target/ktg-admin.jar app.jar
```

## 📊 端口配置

| 服务 | 容器端口 | 主机端口 | 说明 |
|------|----------|----------|------|
| 前端 (nginx) | 80 | 80 | Web 界面 |
| 后端 (Spring Boot) | 8082 | 8082 | API 服务 |
| MySQL | 3306 | 3306 | 数据库 |
| Redis | 6379 | 6379 | 缓存 |
| RabbitMQ | 5672/15672 | 5672/15672 | 消息队列 |
| MinIO | 9000/9001 | 9000/9001 | 对象存储 |

## 🔍 故障排除

### 常见问题

#### 1. 前端构建失败
```bash
# 清理缓存重试
cd ktg-mes-ui
rm -rf node_modules package-lock.json
npm install --legacy-peer-deps
npm run build:prod
```

#### 2. 后端构建失败
```bash
# 清理 Maven 缓存重试
cd ktg-mes
mvn clean
mvn package -DskipTests -X  # -X 显示详细日志
```

#### 3. Docker 构建失败
```bash
# 检查构建产物是否存在
ls -la ktg-mes-ui/dist/
ls -la ktg-mes/ktg-admin/target/ktg-admin.jar

# 强制重新构建
docker-compose -f docker-compose.mes-local.yml build --no-cache
```

### 日志检查
```bash
# 查看容器日志
docker-compose -f docker-compose.mes-local.yml logs mes-frontend
docker-compose -f docker-compose.mes-local.yml logs mes-backend

# 实时监控日志
docker-compose -f docker-compose.mes-local.yml logs -f
```

## 🎯 最佳实践

1. **版本控制**: 构建产物不要提交到 Git
2. **环境隔离**: 开发环境使用本地构建，生产环境使用 CI/CD
3. **缓存利用**: 合理使用 Docker 层缓存
4. **监控构建**: 定期检查构建时间和产物大小
5. **安全扫描**: 定期扫描依赖漏洞

## 📝 更新记录

- **v1.0**: 初始版本，分离式构建架构
- 移除 Docker 内部构建，提升构建效率
- 统一构建脚本，简化操作流程 