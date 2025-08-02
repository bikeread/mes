# 前端单阶段构建：直接使用预构建的dist目录
FROM nginx:alpine

# 设置时区
RUN ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && echo 'Asia/Shanghai' >/etc/timezone

# 删除nginx默认页面
RUN rm -rf /usr/share/nginx/html/*

# 复制预构建的前端静态文件
# 注意：需要在Docker构建前先执行 npm run build:prod
COPY dist/ /usr/share/nginx/html/

# 复制nginx配置
COPY nginx.conf /etc/nginx/nginx.conf

# 暴露端口
EXPOSE 80

# 启动nginx
CMD ["nginx", "-g", "daemon off;"] 