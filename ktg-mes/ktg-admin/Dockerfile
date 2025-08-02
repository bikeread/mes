# 后端单阶段构建：直接使用预构建的jar文件
FROM openjdk:8-jre-alpine

# 安装字体支持，解决UReport字体初始化问题
RUN apk add --no-cache \
    fontconfig \
    ttf-dejavu \
    && fc-cache -f \
    && mkdir -p /usr/share/fonts/truetype

# 设置时区
RUN ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && echo 'Asia/Shanghai' >/etc/timezone

# 创建应用目录
WORKDIR /app

# 创建日志和文件存储目录
RUN mkdir -p /app/logs /app/files

# 复制预构建的JAR文件
# 注意：需要在Docker构建前先执行 mvn clean package -DskipTests
COPY ktg-admin/target/ktg-admin.jar app.jar

# 暴露应用端口
EXPOSE 8082

# 启动后端项目
CMD java ${JAVA_OPTS} -jar app.jar $ARGS