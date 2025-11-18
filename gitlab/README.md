# GitLab Docker Compose 部署

基于 Docker Compose 的 GitLab 生产级部署方案，集成 Traefik 反向代理，支持 HTTP/3、自动 HTTPS 证书管理和域名续签。

## 🚀 功能特性

- ✅ **GitLab CE** - 完整的 DevOps 平台
- ✅ **Traefik 反向代理** - 现代化的云原生边缘路由器
- ✅ **HTTP/3 支持** - 基于 QUIC 协议的下一代 HTTP
- ✅ **自动 HTTPS** - Let's Encrypt 自动证书签发和续期
- ✅ **SSH + HTTPS** - 完整的 Git 访问支持
- ✅ **GitLab Runner** - 内置 CI/CD 执行器
- ✅ **Container Registry** - Docker 镜像私有仓库
- ✅ **GitLab Pages** - 静态网站托管
- ✅ **自动备份** - 数据备份和恢复脚本
- ✅ **安全加固** - 安全头、速率限制、TLS 1.3
- ✅ **监控集成** - Prometheus metrics

## 📋 系统要求

### 硬件要求

- **CPU**: 最少 4 核 (推荐 8 核+)
- **内存**: 最少 4GB (推荐 8GB+)
- **存储**: 最少 20GB (推荐 SSD 100GB+)

### 软件要求

- **操作系统**: Linux (Ubuntu 20.04+, Rocky Linux 9+, CentOS 8+)
- **Docker**: 20.10+
- **Docker Compose**: 2.0+
- **域名**: 已解析到服务器的域名

## 📦 目录结构

```
gitlab/
├── .env                      # 环境变量配置
├── docker-compose.yml        # Docker Compose 配置
├── README.md                 # 本文档
├── config/                   # 配置文件目录
│   ├── traefik.yml          # Traefik 静态配置
│   └── traefik-dynamic.yml  # Traefik 动态配置
├── data/                     # 数据目录
│   ├── traefik/             # Traefik 日志
│   └── letsencrypt/         # SSL 证书
├── backups/                  # 备份目录
├── runner/                   # GitLab Runner 配置
│   └── config/
└── scripts/                  # 辅助脚本
    ├── init.sh              # 初始化脚本
    ├── backup.sh            # 备份脚本
    ├── restore.sh           # 恢复脚本
    └── register-runner.sh   # Runner 注册脚本
```

## 🔧 安装步骤

### 1. 准备工作

#### 1.1 配置域名 DNS

确保以下域名已解析到服务器 IP:

```
code.sky-flux.cn         → 服务器IP (GitLab 主域名)
registry.sky-flux.cn     → 服务器IP (Container Registry)
*.pages.sky-flux.cn      → 服务器IP (GitLab Pages, 可选)
```

#### 1.2 检查 Docker 安装

```bash
docker --version
docker-compose --version  # 或 docker compose version
```

如果未安装，请参考 [Docker 官方文档](https://docs.docker.com/engine/install/)。

### 2. 配置环境变量

编辑 `.env` 文件:

```bash
cd gitlab
vim .env
```

**必须修改的配置:**

```bash
# GitLab 数据目录 (确保有足够空间)
GITLAB_HOME=/srv/gitlab

# GitLab 域名
GITLAB_DOMAIN=code.sky-flux.cn

# 管理员初始密码 (首次登录后请立即修改)
GITLAB_ROOT_PASSWORD=ChangeMe_SecurePassword123!

# Let's Encrypt 邮箱
ACME_EMAIL=admin@sky-flux.cn

# SSH 端口 (如果 22 端口被占用,改为其他端口如 2222)
GITLAB_SSH_PORT=22

# Container Registry 域名
REGISTRY_HOST=registry.sky-flux.cn
```

**可选配置:**

```bash
# 邮件服务 (用于通知和密码重置)
SMTP_ENABLED=true
SMTP_ADDRESS=smtp.example.com
SMTP_PORT=587
SMTP_USER_NAME=gitlab@example.com
SMTP_PASSWORD=your-smtp-password
```

### 3. 初始化环境

```bash
cd scripts
./init.sh
```

这个脚本会:
- 创建必要的数据目录
- 设置正确的权限
- 检查端口占用
- 配置防火墙 (如果适用)

### 4. 启动服务

```bash
cd ..
docker-compose up -d
```

### 5. 查看启动日志

```bash
# 查看所有服务日志
docker-compose logs -f

# 仅查看 GitLab 日志
docker-compose logs -f gitlab

# 仅查看 Traefik 日志
docker-compose logs -f traefik
```

### 6. 等待 GitLab 初始化

GitLab 首次启动需要 5-10 分钟。检查状态:

```bash
# 检查容器状态
docker-compose ps

# 检查 GitLab 健康状态
docker exec gitlab gitlab-ctl status

# 查看 GitLab 初始化进度
docker logs -f gitlab
```

### 7. 访问 GitLab

浏览器访问: `https://code.sky-flux.cn`

**默认管理员账户:**
- 用户名: `root`
- 密码: 见 `.env` 文件中的 `GITLAB_ROOT_PASSWORD`

**首次登录后请立即:**
1. 修改 root 密码
2. 配置 2FA (双因素认证)
3. 创建普通用户账户

## 🔐 安全配置

### 1. SSH 访问配置

如果修改了 SSH 端口 (非 22)，需要配置 Git 客户端:

**方法一: 修改 SSH config** (~/.ssh/config)

```ssh
Host code.sky-flux.cn
    Port 2222
    User git
```

**方法二: 使用完整 URL**

```bash
git clone ssh://git@code.sky-flux.cn:2222/username/project.git
```

### 2. 防火墙配置

```bash
# Rocky Linux / CentOS
sudo firewall-cmd --permanent --add-service=http
sudo firewall-cmd --permanent --add-service=https
sudo firewall-cmd --permanent --add-port=22/tcp  # 或您的 SSH 端口
sudo firewall-cmd --reload

# Ubuntu / Debian
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 22/tcp  # 或您的 SSH 端口
sudo ufw reload
```

### 3. SSL/TLS 配置

Let's Encrypt 证书会自动签发和续期。证书存储在:
- `data/letsencrypt/acme.json`

如果证书签发失败，检查:
1. 域名 DNS 解析是否正确
2. 80/443 端口是否可访问
3. Traefik 日志: `docker-compose logs traefik`

## 🏃 GitLab Runner 配置

### 1. 获取注册令牌

1. 登录 GitLab
2. 进入 **Admin Area** → **CI/CD** → **Runners**
3. 复制注册令牌

### 2. 注册 Runner

```bash
cd scripts
./register-runner.sh <your-registration-token>
```

### 3. 验证 Runner

在 GitLab 管理界面查看 Runner 状态，或运行:

```bash
docker exec gitlab-runner gitlab-runner verify
```

## 📦 Container Registry 使用

### 1. 启用 Registry

默认已启用。访问: `https://registry.sky-flux.cn`

### 2. 登录 Registry

```bash
docker login registry.sky-flux.cn
# 用户名: GitLab 用户名
# 密码: GitLab 密码或访问令牌
```

### 3. 推送镜像

```bash
# 标记镜像
docker tag my-image:latest registry.sky-flux.cn/username/project/my-image:latest

# 推送镜像
docker push registry.sky-flux.cn/username/project/my-image:latest
```

## 💾 备份和恢复

### 备份

```bash
cd scripts
./backup.sh
```

备份文件位置:
- 数据备份: `backups/*.tar`
- 配置备份: `backups/config_*/`

**自动备份 (Cron):**

```bash
# 每天凌晨 2 点备份
0 2 * * * cd /path/to/gitlab/scripts && ./backup.sh >> /var/log/gitlab-backup.log 2>&1
```

### 恢复

```bash
# 查看可用备份
ls -lh backups/*.tar

# 恢复指定备份 (时间戳格式: YYYYMMDD_HHMMSS)
cd scripts
./restore.sh <backup-timestamp>
```

## 📊 监控和日志

### 服务状态

```bash
# 查看所有容器状态
docker-compose ps

# 查看资源使用
docker stats
```

### 日志查看

```bash
# GitLab 应用日志
docker-compose logs -f gitlab

# Traefik 访问日志
docker exec traefik cat /config/access.log

# GitLab 系统日志
docker exec gitlab tail -f /var/log/gitlab/gitlab-rails/production.log
```

### Prometheus Metrics

GitLab Prometheus metrics: `https://code.sky-flux.cn/-/metrics`

### Traefik Dashboard

访问: `https://traefik.code.sky-flux.cn` (需要配置访问控制)

## 🔧 常见问题

### 1. GitLab 启动很慢?

GitLab 首次启动需要初始化数据库和配置，通常需要 5-10 分钟。查看日志确认进度:

```bash
docker logs -f gitlab
```

### 2. 502 Bad Gateway?

可能原因:
- GitLab 还在启动中 (等待几分钟)
- 内存不足 (检查 `docker stats`)
- 配置错误 (检查 `docker-compose logs`)

### 3. SSL 证书签发失败?

检查:
```bash
# 查看 Traefik 日志
docker-compose logs traefik | grep -i error

# 检查域名解析
dig code.sky-flux.cn

# 测试端口可访问性
curl -I http://code.sky-flux.cn
```

### 4. SSH 克隆失败?

如果使用非标准 SSH 端口，配置 `~/.ssh/config`:

```
Host code.sky-flux.cn
    Port 2222
```

### 5. 邮件发送失败?

检查 SMTP 配置:

```bash
docker exec gitlab gitlab-rails console

# 在 Rails console 中测试
Notify.test_email('your@email.com', 'Test', 'Test email').deliver_now
```

### 6. 磁盘空间不足?

清理 Docker 资源:

```bash
# 清理未使用的镜像
docker image prune -a

# 清理 GitLab 旧日志
docker exec gitlab gitlab-ctl registry-garbage-collect

# 查看磁盘使用
df -h
du -sh ${GITLAB_HOME}/*
```

## 🔄 维护操作

### 更新 GitLab

```bash
# 备份数据
cd scripts && ./backup.sh

# 更新镜像
cd ..
docker-compose pull

# 重启服务
docker-compose up -d
```

### 重启服务

```bash
# 重启所有服务
docker-compose restart

# 仅重启 GitLab
docker-compose restart gitlab

# 仅重启 Traefik
docker-compose restart traefik
```

### 停止服务

```bash
# 停止所有服务
docker-compose stop

# 停止并删除容器 (数据保留)
docker-compose down
```

### 完全卸载

```bash
# 停止并删除所有资源
docker-compose down -v

# 删除数据 (谨慎操作!)
sudo rm -rf ${GITLAB_HOME}
sudo rm -rf data/
sudo rm -rf backups/
```

## 📚 参考资料

- [GitLab 官方文档](https://docs.gitlab.com/)
- [Traefik 官方文档](https://doc.traefik.io/traefik/)
- [Docker Compose 文档](https://docs.docker.com/compose/)
- [Let's Encrypt 文档](https://letsencrypt.org/docs/)

## 📝 高级配置

### LDAP 集成

编辑 `docker-compose.yml`，在 `GITLAB_OMNIBUS_CONFIG` 中添加:

```ruby
gitlab_rails['ldap_enabled'] = true
gitlab_rails['ldap_servers'] = YAML.load <<-EOS
  main:
    label: 'LDAP'
    host: 'ldap.example.com'
    port: 389
    uid: 'sAMAccountName'
    bind_dn: 'CN=query,OU=users,DC=example,DC=com'
    password: 'password'
    base: 'OU=users,DC=example,DC=com'
EOS
```

### 对象存储 (S3)

用于存储大文件和附件:

```ruby
gitlab_rails['object_store']['enabled'] = true
gitlab_rails['object_store']['connection'] = {
  'provider' => 'AWS',
  'region' => 'us-east-1',
  'aws_access_key_id' => 'YOUR_ACCESS_KEY',
  'aws_secret_access_key' => 'YOUR_SECRET_KEY'
}
```

### 外部数据库

使用外部 PostgreSQL (提升性能):

```ruby
gitlab_rails['db_adapter'] = 'postgresql'
gitlab_rails['db_encoding'] = 'unicode'
gitlab_rails['db_host'] = 'postgresql.example.com'
gitlab_rails['db_port'] = 5432
gitlab_rails['db_database'] = 'gitlabhq_production'
gitlab_rails['db_username'] = 'gitlab'
gitlab_rails['db_password'] = 'password'

# 禁用内置 PostgreSQL
postgresql['enable'] = false
```

## 🆘 支持

- 问题反馈: [GitLab Issues](https://github.com/your-org/gitlab-docker/issues)
- 官方论坛: [GitLab Forum](https://forum.gitlab.com/)
- 社区支持: [GitLab Discord](https://discord.gg/gitlab)

## 📄 许可证

本项目配置文件基于 MIT 许可证开源。

GitLab 使用 [MIT License](https://gitlab.com/gitlab-org/gitlab/-/blob/master/LICENSE)。

---

**部署愉快! 🎉**
