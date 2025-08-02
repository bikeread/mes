#!/bin/bash

# 后端构建脚本
# 用于在Docker构建前完成Maven项目的构建

set -e  # 遇到错误立即退出

echo "======================================"
echo "开始构建后端项目 (ktg-mes)"
echo "======================================"

# 切换到后端项目目录
cd "$(dirname "$0")/../ktg-mes"

# 检查是否存在 pom.xml
if [ ! -f "pom.xml" ]; then
    echo "错误: 未找到 pom.xml 文件"
    exit 1
fi

# 检查 Java 是否安装
if ! command -v java &> /dev/null; then
    echo "错误: Java 未安装，请先安装 Java JDK 8+"
    exit 1
fi

# 检查 Maven 是否安装
if ! command -v mvn &> /dev/null; then
    echo "错误: Maven 未安装，请先安装 Apache Maven"
    exit 1
fi

echo "Java 版本:"
java -version

echo "Maven 版本:"
mvn --version

# 清理旧的构建文件
echo "清理旧的构建文件..."
mvn clean

# 编译和打包项目
echo "编译和打包项目..."
mvn package -DskipTests -B

# 检查构建结果
JAR_FILE="ktg-admin/target/ktg-admin.jar"
if [ -f "$JAR_FILE" ]; then
    echo "✅ 后端构建成功！"
    echo "构建产物位置: $(pwd)/$JAR_FILE"
    ls -la "$JAR_FILE"
    echo "JAR文件大小: $(du -h "$JAR_FILE" | cut -f1)"
else
    echo "❌ 后端构建失败：未找到 $JAR_FILE"
    exit 1
fi

echo "======================================"
echo "后端构建完成"
echo "======================================" 