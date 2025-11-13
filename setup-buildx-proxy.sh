#!/usr/bin/env bash
set -e

BUILDER_NAME="multi-builder-proxy"
PROXY_PORT="7890"

# Colima 环境下的代理地址（colima 内部的代理地址）
# 可以通过环境变量覆盖
COLIMA_PROXY_HOST="${COLIMA_PROXY_HOST:-192.168.5.2}"
COLIMA_PROXY_URL="http://${COLIMA_PROXY_HOST}:${PROXY_PORT}"

# 构建时使用的代理地址（从容器内访问主机）
# macOS/Linux 使用 host.docker.internal
BUILD_PROXY_HOST="${BUILD_PROXY_HOST:-host.docker.internal}"
BUILD_PROXY_URL="http://${BUILD_PROXY_HOST}:${PROXY_PORT}"

echo "📋 配置信息:"
echo "   Builder 名称: ${BUILDER_NAME}"
echo "   Colima 代理地址: ${COLIMA_PROXY_URL} (传递给 buildkit 容器)"
echo "   构建代理地址: ${BUILD_PROXY_URL} (传递给 sandbox 容器)"
echo

# 检查 Docker 连接
if ! docker info >/dev/null 2>&1; then
  echo "❌ 无法连接到 Docker daemon"
  echo "   请确保 Docker/Colima 正在运行"
  exit 1
fi

echo "🔍 检查 docker buildx 环境 ..."
if ! docker buildx version >/dev/null 2>&1; then
  echo "❌ 未检测到 buildx，请先执行: docker buildx install"
  exit 1
fi

echo "🧹 删除旧 builder（如果存在）..."
if docker buildx inspect "${BUILDER_NAME}" >/dev/null 2>&1; then
  echo "   正在删除旧的 builder..."
  docker buildx rm "${BUILDER_NAME}" >/dev/null 2>&1 || true
  # 等待容器完全停止
  sleep 2
fi

echo "⚙️ 创建 buildkit builder（使用 driver-opt 传递环境变量）..."
if ! docker buildx create \
  --name "${BUILDER_NAME}" \
  --driver docker-container \
  --driver-opt network=host \
  --driver-opt env.HTTP_PROXY="${COLIMA_PROXY_URL}" \
  --driver-opt env.HTTPS_PROXY="${COLIMA_PROXY_URL}" \
  --driver-opt env.NO_PROXY=localhost \
  --use; then
  echo "❌ 创建 builder 失败"
  exit 1
fi

echo "🚀 启动构建器..."
if ! docker buildx inspect "${BUILDER_NAME}" --bootstrap >/dev/null 2>&1; then
  echo "❌ 启动 builder 失败"
  exit 1
fi

echo "✅ Builder 已创建并启动:"
docker buildx inspect "${BUILDER_NAME}"

echo
echo "🌐 验证 BuildKit 容器网络访问 ..."
BUILDKIT_CONTAINER=$(docker ps --filter "name=${BUILDER_NAME}" --format "{{.ID}}" | head -n 1)

if [ -z "$BUILDKIT_CONTAINER" ]; then
  echo "⚠️  未找到 BuildKit 容器，可能尚未启动"
else
  echo "   检查 buildkit 容器内的代理环境变量..."
  docker exec -i "$BUILDKIT_CONTAINER" sh -c "
    echo '   HTTP_PROXY=' \$HTTP_PROXY
    echo '   HTTPS_PROXY=' \$HTTPS_PROXY
    echo '   NO_PROXY=' \$NO_PROXY
  " 2>/dev/null || echo "   ⚠️  无法读取环境变量"
fi

echo
echo "🧪 构建镜像命令示例:"
echo "------------------------------------------------------"
echo "docker buildx build \\"
echo "  --builder ${BUILDER_NAME} \\"
echo "  --platform linux/amd64,linux/arm64 \\"
echo "  --build-arg HTTP_PROXY=${BUILD_PROXY_URL} \\"
echo "  --build-arg HTTPS_PROXY=${BUILD_PROXY_URL} \\"
echo "  --build-arg NO_PROXY=localhost,127.0.0.1,::1 \\"
echo "  -t your-registry/your-image:tag \\"
echo "  --push ."
echo "------------------------------------------------------"
echo
echo "💡 说明:"
echo "   - driver-opt 将环境变量传递给 buildkit 容器（用于拉取基础镜像）"
echo "   - build-arg 将参数传递给 sandbox 容器（用于构建过程中的网络访问）"
echo "   - 如果代理地址需要修改，可以设置环境变量:"
echo "     COLIMA_PROXY_HOST=your-colima-proxy ./setup-buildx-proxy.sh"
echo "     BUILD_PROXY_HOST=your-build-proxy ./setup-buildx-proxy.sh"
echo
echo "✅ Builder 配置完成！"