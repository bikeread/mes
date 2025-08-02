#!/bin/bash

# MES系统一键启动脚本

set -e

echo "🚀 启动MES系统本地开发环境..."

# 检查Docker和Docker Compose是否可用
if ! command -v docker &> /dev/null; then
    echo "❌ 错误: 未找到Docker，请先安装Docker"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ 错误: 未找到Docker Compose，请先安装Docker Compose"
    exit 1
fi

# 检查端口是否被占用
echo "🔍 检查端口占用情况..."
PORTS=(3306 6379 5672 15672 9000 9001 8082 80)
OCCUPIED_PORTS=()

for port in "${PORTS[@]}"; do
    if netstat -tuln | grep ":$port " > /dev/null 2>&1; then
        OCCUPIED_PORTS+=($port)
    fi
done

if [ ${#OCCUPIED_PORTS[@]} -gt 0 ]; then
    echo "⚠️  警告: 以下端口已被占用: ${OCCUPIED_PORTS[*]}"
    echo "请停止占用这些端口的服务，或修改docker-compose.mes-local.yml中的端口映射"
    read -p "是否继续启动? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "❌ 启动已取消"
        exit 1
    fi
fi

# 停止并清理现有容器（如果存在）
echo "🧹 清理现有容器..."
docker-compose -f docker-compose.mes-local.yml down --remove-orphans 2>/dev/null || true

# 构建并启动服务
echo "🔨 构建并启动服务..."
echo "注意: 首次启动需要下载依赖和构建镜像，可能需要较长时间..."

docker-compose -f docker-compose.mes-local.yml up -d --build

# 等待服务启动
echo "⏳ 等待服务启动..."
sleep 10

# 检查服务状态
echo "📊 检查服务状态..."
docker-compose -f docker-compose.mes-local.yml ps

# 等待后端服务就绪
echo "⏳ 等待后端服务就绪..."
max_attempts=30
attempt=1

while [ $attempt -le $max_attempts ]; do
    if curl -f http://localhost:8082/actuator/health > /dev/null 2>&1; then
        echo "✅ 后端服务已就绪!"
        break
    else
        echo "  尝试 $attempt/$max_attempts - 后端服务还未就绪，等待10秒..."
        sleep 10
        ((attempt++))
    fi
done

if [ $attempt -gt $max_attempts ]; then
    echo "❌ 后端服务启动超时，请检查日志:"
    echo "   docker-compose -f docker-compose.mes-local.yml logs mes-backend"
    exit 1
fi

# 初始化MinIO（如果需要）
echo "🗂️  初始化MinIO存储桶..."
if [ -f "scripts/init-minio.sh" ]; then
    docker exec mes-minio-local sh -c "
        until curl -f http://localhost:9000/minio/health/live > /dev/null 2>&1; do
            echo 'MinIO还未就绪，等待5秒...'
            sleep 5
        done
        
        # 安装mc客户端（如果没有）
        if ! command -v mc &> /dev/null; then
            wget https://dl.min.io/client/mc/release/linux-amd64/mc -O /usr/local/bin/mc
            chmod +x /usr/local/bin/mc
        fi
        
        # 配置MinIO连接
        mc config host add local http://localhost:9000 minioadmin minioadmin
        
        # 创建存储桶（如果不存在）
        if ! mc ls local/lx-mes > /dev/null 2>&1; then
            mc mb local/lx-mes
            mc policy set public local/lx-mes
            echo 'MinIO存储桶创建成功'
        else
            echo 'MinIO存储桶已存在'
        fi
    " 2>/dev/null || echo "MinIO初始化跳过（可手动配置）"
fi

echo ""
echo "🎉 MES系统启动成功!"
echo ""
echo "📋 访问地址:"
echo "   🌐 前端应用:      http://localhost"
echo "   🔧 后端API:       http://localhost:8082"
echo "   📊 数据库监控:    http://localhost:8082/druid/ (ruoyi/123456)"
echo "   🐰 RabbitMQ管理:  http://localhost:15672 (mes/mes)"
echo "   📦 MinIO控制台:   http://localhost:9001 (minioadmin/minioadmin)"
echo ""
echo "📝 常用命令:"
echo "   查看日志:   docker-compose -f docker-compose.mes-local.yml logs -f"
echo "   停止服务:   docker-compose -f docker-compose.mes-local.yml down"
echo "   重启服务:   docker-compose -f docker-compose.mes-local.yml restart"
echo ""
echo "🔍 如果遇到问题，请查看 docker-compose-README.md 获取详细说明"