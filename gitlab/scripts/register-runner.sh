#!/bin/bash
# GitLab Runner 注册脚本
# 使用方法: ./register-runner.sh <registration-token>

set -e

if [ -z "$1" ]; then
    echo "使用方法: $0 <registration-token>"
    echo ""
    echo "获取注册令牌:"
    echo "1. 登录 GitLab: https://code.sky-flux.cn"
    echo "2. 进入 Admin Area > CI/CD > Runners"
    echo "3. 复制注册令牌"
    exit 1
fi

REGISTRATION_TOKEN=$1

# 加载环境变量
if [ -f "../.env" ]; then
    source ../.env
else
    echo "错误: 找不到 .env 文件"
    exit 1
fi

echo "====================================="
echo "注册 GitLab Runner"
echo "====================================="

docker exec -it gitlab-runner gitlab-runner register \
  --non-interactive \
  --url "https://${GITLAB_DOMAIN}" \
  --registration-token "${REGISTRATION_TOKEN}" \
  --executor "${RUNNER_EXECUTOR:-docker}" \
  --docker-image "${RUNNER_DOCKER_IMAGE:-alpine:latest}" \
  --description "Docker Runner - $(hostname)" \
  --tag-list "docker,linux" \
  --run-untagged="true" \
  --locked="false" \
  --access-level="not_protected" \
  --docker-privileged \
  --docker-volumes "/var/run/docker.sock:/var/run/docker.sock" \
  --docker-volumes "/cache"

echo "====================================="
echo "Runner 注册成功!"
echo "====================================="
echo ""
echo "验证 Runner 状态:"
docker exec -it gitlab-runner gitlab-runner verify
