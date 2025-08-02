#!/bin/bash

# 业务系统Docker部署脚本
# 支持OA、ERP、CRM系统的统一部署管理

set -e

# 配置变量
DOCKER_REGISTRY=${DOCKER_REGISTRY:-"bikeread2008"}
BUILD_PATH=$(cd "$(dirname "$0")/.." && pwd)

# 颜色输出函数
print_info() {
    echo -e "\033[32m[INFO]\033[0m $1"
}

print_error() {
    echo -e "\033[31m[ERROR]\033[0m $1"
}

print_warning() {
    echo -e "\033[33m[WARNING]\033[0m $1"
}

# 检查必要的工具
check_requirements() {
    print_info "检查部署环境..."
    
    # 检查Docker命令是否存在
    if ! command -v docker >/dev/null 2>&1; then
        print_error "Docker命令未找到，请确保Docker已安装并在PATH中"
        exit 1
    fi
    
    # 检查Docker是否可以正常工作
    if ! docker --version >/dev/null 2>&1; then
        print_error "Docker无法正常工作"
        exit 1
    fi
    
    # 检查Docker Compose V2
    if ! docker compose version >/dev/null 2>&1; then
        print_error "Docker Compose V2未安装或不可用"
        print_info "请安装Docker Compose V2或确保Docker版本支持compose子命令"
        exit 1
    fi
    
    print_info "环境检查通过"
    print_info "Docker版本: $(docker --version)"
    print_info "Docker Compose版本: $(docker compose version --short)"
}

# 构建所有镜像
build_images() {
    print_info "开始构建所有服务镜像..."
    
    cd $BUILD_PATH
    
    # 构建OA系统镜像
    print_info "构建OA系统镜像..."
    docker build -t ${DOCKER_REGISTRY}/oasys:1.0.5 .
    
    # 构建CRM后端镜像
    if [ -d "yshop-crm/yshop-server" ]; then
        print_info "构建CRM后端镜像..."
        docker build -t ${DOCKER_REGISTRY}/crm-backend:1.0.0 ./yshop-crm/yshop-server
    else
        print_warning "未找到CRM后端目录，跳过CRM后端构建"
    fi
    
    # 构建CRM前端镜像
    if [ -d "yshop-crm-vue" ]; then
        print_info "构建CRM前端镜像..."
        docker build -t ${DOCKER_REGISTRY}/crm-frontend:1.0.0 ./yshop-crm-vue
    else
        print_warning "未找到CRM前端目录，跳过CRM前端构建"
    fi
    
    print_info "所有镜像构建完成"
}

# 推送镜像到私有仓库
push_images() {
    print_info "推送镜像到私有仓库..."
    
    # 推送OA系统镜像
    docker push ${DOCKER_REGISTRY}/oasys:1.0.5
    
    # 推送CRM镜像（如果存在）
    if docker images | grep -q "${DOCKER_REGISTRY}/crm-backend"; then
        docker push ${DOCKER_REGISTRY}/crm-backend:1.0.0
    fi
    
    if docker images | grep -q "${DOCKER_REGISTRY}/crm-frontend"; then
        docker push ${DOCKER_REGISTRY}/crm-frontend:1.0.0
    fi
    
    print_info "镜像推送完成"
}

# 环境检测函数
detect_environment() {
    # 检测是否是WSL2环境
    if grep -q "microsoft" /proc/version 2>/dev/null || grep -q "WSL" /proc/version 2>/dev/null; then
        echo "wsl2"
    else
        echo "linux"
    fi
}

# 服务器部署
deploy_server() {
    print_info "开始服务器部署..."
    
    cd $BUILD_PATH
    
    # 检测环境并选择合适的配置文件
    ENVIRONMENT=$(detect_environment)
    if [ "$ENVIRONMENT" = "wsl2" ]; then
        COMPOSE_FILE="docker-compose.local.yml"
        print_info "检测到WSL2环境，使用Docker管理卷配置 (兼容模式)"
        # WSL2环境下不创建bind mount目录，避免挂载冲突
    else
        COMPOSE_FILE="docker-compose.linux.yml"
        print_info "检测到Linux环境，使用bind mount配置 (高性能模式)"
        # 只在Linux环境下创建bind mount目录
        print_info "创建数据目录..."
        mkdir -p ./data/files ./data/logs
        mkdir -p ./data/mysql ./data/redis
        mkdir -p ./data/erp/logs 
        mkdir -p ./data/crm/logs ./data/crm
        mkdir -p ./data/mes/logs ./data/mes/upload ./data/mes/rabbitmq ./data/mes/minio
        mkdir -p ./data/certbot/etc ./data/certbot/var ./data/certbot/webroot
    fi
    
    print_info "使用配置文件: $COMPOSE_FILE"
    
    # 拉取最新镜像
    print_info "拉取最新镜像..."
    docker compose -f $COMPOSE_FILE pull
    
    # 停止旧容器（生产环境优雅停止）
    print_info "优雅停止旧容器..."
    docker compose -f $COMPOSE_FILE down --timeout 60 || true
    
    # 启动新容器
    print_info "启动新容器..."
    docker compose -f $COMPOSE_FILE up -d --force-recreate
    
    # 等待服务启动
    print_info "等待服务启动..."
    sleep 30
    
    # 申请SSL证书（首次部署）
    apply_ssl_cert
    
    # 检查服务状态
    if docker compose -f $COMPOSE_FILE ps | grep -q "Up"; then
        print_info "服务启动成功"
        docker compose -f $COMPOSE_FILE ps
    else
        print_error "服务启动失败"
        docker compose -f $COMPOSE_FILE logs
        exit 1
    fi
}

# 查看服务状态
status() {
    cd $BUILD_PATH
    print_info "服务状态:"
    docker compose -f $COMPOSE_FILE ps
    
    print_info "服务日志:"
    docker compose -f $COMPOSE_FILE logs --tail=50
}

# 申请SSL证书
apply_ssl_cert() {
    print_info "申请SSL证书..."
    
    # 检查是否已有证书
    if [ -d "./data/certbot/etc/live/oa.llszone.com" ]; then
        print_info "SSL证书已存在，跳过申请"
        return 0
    fi
    
    # 使用内置的管理员邮箱配置
    ADMIN_EMAIL="bikeread2008@gmail.com"
    print_info "使用管理员邮箱: $ADMIN_EMAIL"
    
    # 首次申请证书
    print_info "为域名 oa.llszone.com、erp.llszone.com 和 crm.llszone.com 申请SSL证书..."
    docker compose -f $COMPOSE_FILE run --rm certbot
    
    # 重新加载nginx配置
    print_info "重新加载nginx配置..."
    docker compose -f $COMPOSE_FILE exec nginx nginx -s reload
    
    print_info "SSL证书申请完成"
}

# 启动证书续期服务
start_cert_renewal() {
    print_info "启动证书续期服务..."
    cd $BUILD_PATH
    
    # 启动续期服务
    docker compose -f $COMPOSE_FILE up -d certbot-renew
    
    print_info "证书续期服务已启动，将每12小时检查一次证书状态"
}

# 停止服务
stop() {
    cd $BUILD_PATH
    print_info "停止服务..."
    docker compose -f $COMPOSE_FILE down
    print_info "服务已停止"
}

# 完整部署流程
full_deploy() {
    check_requirements
    build_images
    push_images
    deploy_server
}

# 帮助信息
show_help() {
    echo "业务系统Docker部署脚本"
    echo ""
    echo "用法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  build        构建所有服务镜像（OA、CRM前后端）"
    echo "  push         推送镜像到私有仓库"
    echo "  deploy       在服务器部署所有服务"
    echo "  full         完整部署流程(构建+推送+部署)"
    echo "  ssl          申请SSL证书"
    echo "  renew        启动证书续期服务"
    echo "  status       查看服务状态"
    echo "  stop         停止服务"
    echo "  help         显示此帮助信息"
    echo ""
    echo "环境变量:"
    echo "  DOCKER_REGISTRY  Docker私有仓库地址 (默认: bikeread2008)"
    echo ""
    echo "支持的服务:"
    echo "  - OA系统 (oa.llszone.com)"
    echo "  - ERP系统 (erp.llszone.com)"
    echo "  - CRM系统 (crm.llszone.com)"
    echo "  - MES系统 (mes.llszone.com)"
    echo ""
    echo "注意："
    echo "  - 本地docker环境配置已内置在docker-compose.local.yml中，无需.env文件"
    echo "  - SSL证书使用内置邮箱: bikeread2008@gmail.com"
    echo "  - CRM服务需要先运行本地构建脚本生成JAR包"
    echo ""
    echo "示例:"
    echo "  $0 full                              # 完整部署所有服务"
    echo "  $0 build                             # 仅构建镜像"
    echo "  DOCKER_REGISTRY=your-registry.com $0 build   # 指定仓库构建"
}

# 主程序
main() {
    case "${1:-help}" in
        "build")
            check_requirements
            build_images
            ;;
        "push")
            check_requirements
            push_images
            ;;
        "deploy")
            check_requirements
            deploy_server
            ;;
        "full")
            full_deploy
            ;;
        "ssl")
            check_requirements
            apply_ssl_cert
            ;;
        "renew")
            check_requirements
            start_cert_renewal
            ;;
        "status")
            status
            ;;
        "stop")
            stop
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            print_error "未知选项: $1"
            show_help
            exit 1
            ;;
    esac
}

# 执行主程序
main "$@" 