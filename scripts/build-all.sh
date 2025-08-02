#!/bin/bash

# 总体构建脚本
# 用于一次性构建前端和后端项目

set -e  # 遇到错误立即退出

SCRIPT_DIR="$(dirname "$0")"

echo "=========================================="
echo "🚀 开始构建 MES 系统 (前端 + 后端)"
echo "=========================================="

# 记录开始时间
START_TIME=$(date +%s)

# 构建后端
echo ""
echo "📦 步骤 1/2: 构建后端项目"
echo "------------------------------------------"
bash "$SCRIPT_DIR/build-backend.sh"

# 构建前端
echo ""
echo "🎨 步骤 2/2: 构建前端项目"
echo "------------------------------------------"
bash "$SCRIPT_DIR/build-frontend.sh"

# 计算构建时间
END_TIME=$(date +%s)
BUILD_TIME=$((END_TIME - START_TIME))

echo ""
echo "=========================================="
echo "🎉 MES 系统构建完成！"
echo "=========================================="
echo "总耗时: ${BUILD_TIME} 秒"
echo ""
echo "构建产物："
echo "  📁 前端: ktg-mes-ui/dist/"
echo "  📦 后端: ktg-mes/ktg-admin/target/ktg-admin.jar"
echo ""
echo "下一步："
echo "  🐳 运行 docker-compose 构建和启动容器"
echo "  👉 docker-compose -f docker-compose.mes-local.yml up --build"
echo "=========================================="

# 询问是否初始化MinIO
echo ""
read -p "🗂️  是否需要初始化MinIO存储桶? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo ""
    echo "🗂️  开始初始化MinIO存储桶..."
    echo "------------------------------------------"
    
    # 检查Docker是否运行
    if ! docker info > /dev/null 2>&1; then
        echo "❌ 错误: Docker未运行，请先启动Docker"
        exit 1
    fi
    
    # 检查MinIO容器是否存在并运行
    if ! docker ps | grep -q "mes-minio-local"; then
        echo "❌ 错误: MinIO容器(mes-minio-local)未运行"
        echo "请先启动MinIO容器:"
        echo "  docker-compose -f docker-compose.mes-local.yml up -d minio"
        exit 1
    fi
    
    # 初始化MinIO存储桶
    echo "正在初始化MinIO存储桶..."
    docker exec mes-minio-local sh -c "
        echo '⏳ 等待MinIO服务就绪...'
        until curl -f http://localhost:9000/minio/health/live > /dev/null 2>&1; do
            echo '  MinIO还未就绪，等待5秒...'
            sleep 5
        done
        
        echo '📦 安装mc客户端...'
        # 安装mc客户端（如果没有）
        if ! command -v mc &> /dev/null; then
            wget -q https://dl.min.io/client/mc/release/linux-amd64/mc -O /usr/local/bin/mc
            chmod +x /usr/local/bin/mc
            echo '  mc客户端安装完成'
        else
            echo '  mc客户端已存在'
        fi
        
        echo '🔗 配置MinIO连接...'
        # 配置MinIO连接
        mc alias set local http://localhost:9000 minioadmin minioadmin > /dev/null 2>&1
        
        echo '📁 创建存储桶...'
        # 创建存储桶（如果不存在）
        if ! mc ls local/lxmes > /dev/null 2>&1; then
            mc mb local/lxmes > /dev/null 2>&1
            mc anonymous set public local/lxmes > /dev/null 2>&1
            echo '  ✅ MinIO存储桶 lxmes 创建成功'
        else
            echo '  ✅ MinIO存储桶 lxmes 已存在'
        fi
        
        echo '🎯 存储桶配置完成'
    " 2>/dev/null || {
        echo "❌ MinIO初始化失败，请手动配置"
        echo "手动配置步骤:"
        echo "  1. 访问 http://localhost:9001"
        echo "  2. 使用 minioadmin/minioadmin 登录"
        echo "  3. 创建名为 'lxmes' 的存储桶"
        echo "  4. 设置存储桶策略为 public"
    }
    
    echo ""
    echo "🗂️  MinIO初始化完成！"
    echo "   访问控制台: http://localhost:9001 (minioadmin/minioadmin)"
    echo ""
fi

echo "🚀 全部操作完成！" 