#!/bin/bash
# GitLab 监控脚本
# 使用方法: ./monitor.sh

set -e

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo "========================================="
echo "GitLab 系统监控"
echo "时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo "========================================="

# 容器状态
echo -e "\n${GREEN}=== 容器状态 ===${NC}"
docker-compose ps

# 资源使用
echo -e "\n${GREEN}=== 资源使用 ===${NC}"
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}"

# GitLab 健康检查
echo -e "\n${GREEN}=== GitLab 服务状态 ===${NC}"
if docker exec gitlab gitlab-ctl status 2>/dev/null; then
    echo -e "${GREEN}✓ GitLab 服务正常${NC}"
else
    echo -e "${RED}✗ GitLab 服务异常${NC}"
fi

# 检查 GitLab 数据库
echo -e "\n${GREEN}=== 数据库连接 ===${NC}"
if docker exec gitlab gitlab-rake gitlab:db:check 2>/dev/null | grep -q "Database is up-to-date"; then
    echo -e "${GREEN}✓ 数据库连接正常${NC}"
else
    echo -e "${YELLOW}⚠ 数据库检查失败${NC}"
fi

# 磁盘使用
echo -e "\n${GREEN}=== 磁盘使用 ===${NC}"
if [ -f "../.env" ]; then
    source ../.env
    if [ -d "${GITLAB_HOME}" ]; then
        du -sh ${GITLAB_HOME}/* 2>/dev/null | sort -h
        echo ""
        df -h ${GITLAB_HOME}
    fi
fi

# SSL 证书状态
echo -e "\n${GREEN}=== SSL 证书状态 ===${NC}"
if [ -f "../data/letsencrypt/acme.json" ]; then
    CERT_SIZE=$(stat -f%z "../data/letsencrypt/acme.json" 2>/dev/null || stat -c%s "../data/letsencrypt/acme.json" 2>/dev/null)
    if [ "$CERT_SIZE" -gt 100 ]; then
        echo -e "${GREEN}✓ SSL 证书已配置 (文件大小: ${CERT_SIZE} bytes)${NC}"
    else
        echo -e "${YELLOW}⚠ SSL 证书文件较小,可能未正确配置${NC}"
    fi
else
    echo -e "${RED}✗ SSL 证书文件不存在${NC}"
fi

# Runner 状态
echo -e "\n${GREEN}=== GitLab Runner 状态 ===${NC}"
if docker exec gitlab-runner gitlab-runner verify 2>/dev/null; then
    echo -e "${GREEN}✓ Runner 验证成功${NC}"
else
    echo -e "${YELLOW}⚠ Runner 未配置或验证失败${NC}"
fi

# 网络连接
echo -e "\n${GREEN}=== 网络连接 ===${NC}"
if [ -f "../.env" ]; then
    source ../.env

    # 检查 HTTP
    if curl -s -o /dev/null -w "%{http_code}" http://localhost | grep -q "200\|301\|302"; then
        echo -e "${GREEN}✓ HTTP (80) 端口可访问${NC}"
    else
        echo -e "${RED}✗ HTTP (80) 端口不可访问${NC}"
    fi

    # 检查 HTTPS
    if curl -s -o /dev/null -w "%{http_code}" https://localhost -k | grep -q "200\|301\|302"; then
        echo -e "${GREEN}✓ HTTPS (443) 端口可访问${NC}"
    else
        echo -e "${RED}✗ HTTPS (443) 端口不可访问${NC}"
    fi

    # 检查 SSH
    if nc -z localhost ${GITLAB_SSH_PORT} 2>/dev/null; then
        echo -e "${GREEN}✓ SSH (${GITLAB_SSH_PORT}) 端口可访问${NC}"
    else
        echo -e "${RED}✗ SSH (${GITLAB_SSH_PORT}) 端口不可访问${NC}"
    fi
fi

# 最近的日志错误
echo -e "\n${GREEN}=== 最近的错误日志 (最多 10 条) ===${NC}"
docker-compose logs --tail=1000 2>/dev/null | grep -i "error\|fatal\|exception" | tail -10 || echo "无错误日志"

# 备份信息
echo -e "\n${GREEN}=== 备份状态 ===${NC}"
if [ -d "../backups" ]; then
    BACKUP_COUNT=$(ls -1 ../backups/*.tar 2>/dev/null | wc -l)
    echo "备份文件数量: $BACKUP_COUNT"
    echo "最近的备份:"
    ls -lht ../backups/*.tar 2>/dev/null | head -3
else
    echo -e "${YELLOW}⚠ 备份目录不存在${NC}"
fi

# 系统负载
echo -e "\n${GREEN}=== 系统负载 ===${NC}"
if command -v uptime &> /dev/null; then
    uptime
fi

# 总结
echo -e "\n========================================="
echo -e "${GREEN}监控完成${NC}"
echo "========================================="
