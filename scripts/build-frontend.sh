#!/bin/bash

# 前端构建脚本
# 用于在Docker构建前完成Vue项目的构建

set -e  # 遇到错误立即退出

echo "======================================"
echo "开始构建前端项目 (ktg-mes-ui)"
echo "======================================"

# 切换到前端项目目录
cd "$(dirname "$0")/../ktg-mes-ui"

# 检查是否存在 package.json
if [ ! -f "package.json" ]; then
    echo "错误: 未找到 package.json 文件"
    exit 1
fi

# 检查 Node.js 是否安装
if ! command -v node &> /dev/null; then
    echo "错误: Node.js 未安装，请先安装 Node.js"
    exit 1
fi

# 检查 npm 是否安装
if ! command -v npm &> /dev/null; then
    echo "错误: npm 未安装，请先安装 npm"
    exit 1
fi

echo "Node.js 版本: $(node --version)"
echo "npm 版本: $(npm --version)"

# 清理旧的构建文件
echo "清理旧的构建文件..."
rm -rf dist/
rm -rf node_modules/.cache/

# 安装依赖
echo "安装前端依赖..."
npm install --legacy-peer-deps --no-audit

# 构建生产版本
echo "构建生产版本..."
# 已在 vue.config.js 中修复 Node.js 17+ 兼容性问题（禁用压缩插件）
npm run build:prod

# 检查构建结果
if [ -d "dist" ]; then
    echo "✅ 前端构建成功！"
    echo "构建产物位置: $(pwd)/dist"
    ls -la dist/
else
    echo "❌ 前端构建失败：未找到 dist 目录"
    exit 1
fi

echo "======================================"
echo "前端构建完成"
echo "======================================" 