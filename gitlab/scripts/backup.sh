#!/bin/bash
# GitLab 备份脚本
# 使用方法: ./backup.sh

set -e

# 加载环境变量
if [ -f "../.env" ]; then
    source ../.env
else
    echo "错误: 找不到 .env 文件"
    exit 1
fi

echo "====================================="
echo "GitLab 备份开始"
echo "时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo "====================================="

# 创建备份
echo "正在创建 GitLab 备份..."
docker exec -t gitlab gitlab-backup create

# 备份配置文件
echo "正在备份配置文件..."
BACKUP_DIR="../backups/config_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"

docker exec -t gitlab tar -czf /tmp/gitlab-config.tar.gz -C /etc/gitlab .
docker cp gitlab:/tmp/gitlab-config.tar.gz "$BACKUP_DIR/"
docker exec -t gitlab rm /tmp/gitlab-config.tar.gz

echo "配置文件已备份到: $BACKUP_DIR"

# 清理旧备份 (保留最近 7 天)
echo "正在清理旧备份..."
find ../backups -name "*.tar" -mtime +${BACKUP_RETENTION_DAYS:-7} -delete
find ../backups -type d -name "config_*" -mtime +${BACKUP_RETENTION_DAYS:-7} -exec rm -rf {} + 2>/dev/null || true

echo "====================================="
echo "GitLab 备份完成"
echo "时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo "====================================="
