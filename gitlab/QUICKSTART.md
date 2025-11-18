# GitLab 快速启动指南

5 分钟快速部署 GitLab！

## 前置要求

- ✅ 已安装 Docker 和 Docker Compose
- ✅ 域名已解析到服务器
- ✅ 开放端口: 80, 443, 22 (或自定义 SSH 端口)
- ✅ 服务器至少 4GB 内存

## 快速开始

### 1. 配置环境变量 (2 分钟)

```bash
cd gitlab
cp .env.example .env
vim .env
```

**最少需要修改:**

```bash
GITLAB_HOME=/srv/gitlab                      # 数据存储路径
GITLAB_DOMAIN=code.sky-flux.cn               # 你的域名
GITLAB_ROOT_PASSWORD=YourSecurePassword      # 管理员密码
ACME_EMAIL=admin@sky-flux.cn                 # Let's Encrypt 邮箱
REGISTRY_HOST=registry.sky-flux.cn           # Registry 域名
```

### 2. 初始化环境 (1 分钟)

```bash
cd scripts
./init.sh
```

### 3. 启动服务 (1 分钟)

```bash
cd ..
docker-compose up -d
```

### 4. 查看日志

```bash
docker-compose logs -f gitlab
```

等待消息: `gitlab Reconfigured!`

### 5. 访问 GitLab (1 分钟)

浏览器打开: `https://code.sky-flux.cn`

**登录信息:**
- 用户名: `root`
- 密码: 你在 `.env` 中设置的 `GITLAB_ROOT_PASSWORD`

## 首次登录后

### 1. 修改密码

Settings → Password → 修改为更安全的密码

### 2. 启用 2FA (推荐)

Settings → Account → Two-Factor Authentication

### 3. 创建第一个项目

New Project → Create blank project

### 4. 配置 SSH 密钥

```bash
# 生成 SSH 密钥 (如果没有)
ssh-keygen -t ed25519 -C "your@email.com"

# 复制公钥
cat ~/.ssh/id_ed25519.pub
```

GitLab: Settings → SSH Keys → 粘贴公钥

### 5. 测试 Git 访问

```bash
# HTTPS 克隆
git clone https://code.sky-flux.cn/username/project.git

# SSH 克隆
git clone git@code.sky-flux.cn:username/project.git
```

## 配置 GitLab Runner (可选)

### 1. 获取注册令牌

Admin Area → CI/CD → Runners → 复制注册令牌

### 2. 注册 Runner

```bash
cd scripts
./register-runner.sh <your-registration-token>
```

### 3. 验证 Runner

Admin Area → CI/CD → Runners → 查看在线 Runner

## 常用命令

```bash
# 查看状态
docker-compose ps

# 查看日志
docker-compose logs -f

# 重启服务
docker-compose restart

# 停止服务
docker-compose stop

# 备份数据
cd scripts && ./backup.sh

# 更新 GitLab
docker-compose pull && docker-compose up -d
```

## 故障排除

### GitLab 启动失败?

```bash
# 检查日志
docker-compose logs gitlab

# 检查资源
docker stats

# 检查磁盘空间
df -h
```

### 502 错误?

GitLab 首次启动需要 5-10 分钟，请耐心等待。

### SSL 证书问题?

```bash
# 检查 Traefik 日志
docker-compose logs traefik

# 验证域名解析
dig code.sky-flux.cn

# 测试端口
curl -I http://code.sky-flux.cn
```

## 下一步

- 📖 阅读完整文档: [README.md](README.md)
- 🔒 配置安全设置
- 📧 配置邮件服务
- 👥 创建用户和组
- 🚀 开始你的第一个 CI/CD 流水线

## 需要帮助?

- 📚 [GitLab 官方文档](https://docs.gitlab.com/)
- 💬 [GitLab 论坛](https://forum.gitlab.com/)
- 🐛 [问题反馈](https://github.com/your-org/gitlab-docker/issues)

---

**开始使用 GitLab 吧! 🚀**
