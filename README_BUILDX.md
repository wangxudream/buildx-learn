### colima环境下buildx使用
```
colima 配置代理后
colima ssh 进入colima虚拟机后通过env可查看到colima内部的代理环境变量为
HTTP_PROXY=http://192.168.5.2:7890
```
#### buildx
```
# 创建buildkit
# driver-opt 将环境变量传递给buildkit容器
docker buildx create \
  --name multi-builder-proxy \
  --driver docker-container \
  --driver-opt network=host \
  --driver-opt env.HTTP_PROXY=http://192.168.5.2:7890 \
  --driver-opt env.HTTPS_PROXY=http://192.168.5.2:7890 \
  --driver-opt env.NO_PROXY=localhost \
  --use

# 启动构建器
docker buildx inspect multi-builder-proxy --bootstrap

# 构建镜像并推送
# build-arg 将参数传递给sandbox容器
# platform 指定构建的镜像的架构
# push 直接推送到远程仓库
docker buildx build \
  --builder multi-builder-proxy \
  --platform linux/amd64,linux/arm64 \
  --build-arg HTTP_PROXY=http://host.docker.internal:7890 \
  --build-arg HTTPS_PROXY=http://host.docker.internal:7890 \
  --build-arg NO_PROXY=localhost,127.0.0.1,::1 \
  -t registry.cn-hangzhou.aliyuncs.com/demo/buildx-image:v3 \
  --push .

```
