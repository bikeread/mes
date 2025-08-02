#!/bin/bash

# MinIO 初始化脚本
# 等待MinIO服务启动并创建必要的存储桶

echo "等待MinIO服务启动..."

# 等待MinIO API可用
while ! curl -f http://localhost:9000/minio/health/live > /dev/null 2>&1; do
    echo "MinIO还未就绪，等待5秒..."
    sleep 5
done

echo "MinIO服务已启动，开始初始化..."

# 使用mc客户端配置MinIO连接
mc config host add local http://localhost:9000 minioadmin minioadmin

# 检查存储桶是否存在，不存在则创建
if ! mc ls local/lx-mes > /dev/null 2>&1; then
    echo "创建存储桶: lx-mes"
    mc mb local/lx-mes
    
    # 设置存储桶策略为公共读取（根据需要调整）
    mc policy set public local/lx-mes
    
    echo "存储桶 lx-mes 创建成功"
else
    echo "存储桶 lx-mes 已存在"
fi

# 创建上传目录结构
echo "创建基础目录结构..."
mc mkdir -p local/lx-mes/uploads/images
mc mkdir -p local/lx-mes/uploads/documents
mc mkdir -p local/lx-mes/uploads/temp

echo "MinIO 初始化完成！" 