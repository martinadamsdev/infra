#!/bin/bash
# GitLab 恢复脚本
# 使用方法: ./restore.sh <backup-timestamp>

set -e

if [ -z "$1" ]; then
    echo "使用方法: $0 <backup-timestamp>"
    echo ""
    echo "可用的备份:"
    ls -lh ../backups/*.tar 2>/dev/null || echo "没有找到备份文件"
    exit 1
fi

BACKUP_TIMESTAMP=$1

echo "====================================="
echo "GitLab 恢复"
echo "备份时间戳: $BACKUP_TIMESTAMP"
echo "====================================="

# 停止相关服务
echo "正在停止 GitLab 服务..."
docker exec -t gitlab gitlab-ctl stop puma
docker exec -t gitlab gitlab-ctl stop sidekiq

# 恢复数据
echo "正在恢复 GitLab 数据..."
docker exec -t gitlab gitlab-backup restore BACKUP=$BACKUP_TIMESTAMP

# 恢复配置文件 (如果存在)
CONFIG_BACKUP="../backups/config_${BACKUP_TIMESTAMP}/gitlab-config.tar.gz"
if [ -f "$CONFIG_BACKUP" ]; then
    echo "正在恢复配置文件..."
    docker cp "$CONFIG_BACKUP" gitlab:/tmp/
    docker exec -t gitlab tar -xzf /tmp/gitlab-config.tar.gz -C /etc/gitlab
    docker exec -t gitlab rm /tmp/gitlab-config.tar.gz
fi

# 重启 GitLab
echo "正在重启 GitLab..."
docker exec -t gitlab gitlab-ctl restart

echo "====================================="
echo "GitLab 恢复完成"
echo "====================================="
