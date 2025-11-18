#!/bin/bash
# GitLab 初始化脚本
# 使用方法: ./init.sh

set -e

echo "====================================="
echo "GitLab 环境初始化"
echo "====================================="

# 检查 Docker 和 Docker Compose
if ! command -v docker &> /dev/null; then
    echo "错误: 未安装 Docker"
    exit 1
fi

if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    echo "错误: 未安装 Docker Compose"
    exit 1
fi

# 加载环境变量
if [ -f "../.env" ]; then
    source ../.env
else
    echo "错误: 找不到 .env 文件"
    exit 1
fi

# 创建必要的目录
echo "正在创建数据目录..."
sudo mkdir -p ${GITLAB_HOME}/{config,logs,data}
sudo mkdir -p ../backups
sudo mkdir -p ../data/{traefik,letsencrypt}
sudo mkdir -p ../runner/config

# 设置权限
echo "正在设置目录权限..."
sudo chown -R $(id -u):$(id -g) ../backups
sudo chown -R $(id -u):$(id -g) ../data
sudo chown -R $(id -u):$(id -g) ../runner
sudo chmod 600 ../data/letsencrypt/acme.json 2>/dev/null || sudo touch ../data/letsencrypt/acme.json && sudo chmod 600 ../data/letsencrypt/acme.json

# 检查端口占用
echo "正在检查端口占用..."
PORTS=(80 443 ${GITLAB_SSH_PORT})
for port in "${PORTS[@]}"; do
    if ss -tuln | grep -q ":${port} "; then
        echo "警告: 端口 $port 已被占用"
        ss -tuln | grep ":${port} "
    fi
done

# 配置防火墙 (可选)
if command -v firewall-cmd &> /dev/null; then
    echo "正在配置防火墙..."
    sudo firewall-cmd --permanent --add-service=http
    sudo firewall-cmd --permanent --add-service=https
    sudo firewall-cmd --permanent --add-port=${GITLAB_SSH_PORT}/tcp
    sudo firewall-cmd --reload
fi

echo "====================================="
echo "初始化完成!"
echo "====================================="
echo ""
echo "下一步:"
echo "1. 编辑 .env 文件,设置域名和密码"
echo "2. 运行: cd .. && docker-compose up -d"
echo "3. 查看日志: docker-compose logs -f gitlab"
echo "4. 访问 GitLab: https://${GITLAB_DOMAIN}"
echo ""
echo "默认管理员账户:"
echo "  用户名: root"
echo "  密码: 见 .env 文件中的 GITLAB_ROOT_PASSWORD"
