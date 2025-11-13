# 使用Eclipse Temurin 11作为基础镜像（更稳定）
FROM  nginx:mainline-alpine-perl
#FROM eclipse-temurin:11-jre-alpine

# 设置工作目录
WORKDIR /app

# 复制编译好的Java类文件
# COPY src/main/java/com/example/HelloBuildx.class /app/

# 设置入口点
ENTRYPOINT ["java", "com.example.HelloBuildx"]
