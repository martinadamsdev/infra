# Rocky Linux 9 腾讯云环境配置脚本

适用于腾讯云服务器的 Rocky Linux 9.x 自动化配置脚本集合。

## 📋 脚本列表

### 1. `setup-rocky-mirrors.sh` - Rocky Linux 系统镜像源配置

配置 Rocky Linux 系统仓库使用腾讯云镜像源，加速软件包下载和系统更新。

**功能特性：**
- ✅ 自动检测并使用腾讯云内网镜像（`mirrors.tencentyun.com`）
- ✅ 内网不可用时自动降级到外网镜像（`mirrors.cloud.tencent.com`）
- ✅ 自动备份原有仓库配置文件
- ✅ 同时配置 EPEL 仓库镜像（如果已安装）
- ✅ 支持 Rocky Linux 8 和 9
- ✅ 参考 Dockerfile 风格优化

**影响的仓库：**
- BaseOS
- AppStream
- Extras
- EPEL (如果已安装)

### 2. `docker.sh` - Docker CE 安装脚本

在 Rocky Linux 9.x 上自动安装最新版本的 Docker CE。

**功能特性：**
- ✅ 使用腾讯云镜像源下载 Docker CE（内网优先，外网降级）
- ✅ 自动移除旧版本 Docker
- ✅ 安装完整的 Docker 工具链（docker-ce, docker-compose-plugin, buildx-plugin 等）
- ✅ 自动启动并设置开机自启
- ✅ 运行健康检查验证安装
- ✅ 参考 Dockerfile 风格优化

**安装的组件：**
- docker-ce (Docker 引擎)
- docker-ce-cli (Docker 命令行工具)
- containerd.io (容器运行时)
- docker-buildx-plugin (BuildKit 构建工具)
- docker-compose-plugin (Docker Compose V2)
- docker-ce-rootless-extras (Rootless 模式支持)

## 🚀 使用方法

### 推荐顺序（首次配置）

#### 第一步：配置系统镜像源（可选但推荐）

```bash
# 以 root 或 sudo 运行
sudo bash setup-rocky-mirrors.sh
```

**输出示例：**
```
[INFO] Starting Rocky Linux mirror configuration for Tencent Cloud...
[INFO] Checking OS version...
[INFO] Detected: Rocky Linux release 9.6 (Blue Onyx)
[INFO] Backing up existing repository files...
[INFO] Backup created at: /etc/yum.repos.d/backup-20251118-132405
[INFO] Configuring Rocky Linux mirrors with Tencent Cloud...
==> Testing mirror: http://mirrors.tencentyun.com
[INFO] ✓ Using internal Tencent Cloud mirror (mirrors.tencentyun.com)
==> Replacing official mirrors with: http://mirrors.tencentyun.com
[INFO] Repository files updated successfully
[INFO] Configuration script completed successfully!
```

#### 第二步：安装 Docker CE

```bash
# 以 root 或 sudo 运行
sudo bash docker.sh
```

**输出示例：**
```
[INFO] Starting Docker CE installation for Rocky Linux 9.6...
[INFO] Installing required dependencies...
[INFO] Configuring Docker CE repository with Tencent Cloud mirror...
==> Testing mirror: http://mirrors.tencentyun.com
[INFO] ✓ Using internal Tencent Cloud mirror (mirrors.tencentyun.com)
[INFO] Installing Docker CE (latest version)...
[INFO] Docker CE installed successfully
[INFO] Docker version: Docker version 29.0.2, build ...
[INFO] Installation script completed successfully!
```

### 单独使用

如果只需要安装 Docker（不修改系统镜像源）：

```bash
sudo bash docker.sh
```

如果只需要配置系统镜像源（不安装 Docker）：

```bash
sudo bash setup-rocky-mirrors.sh
```

## 🏗️ 工作原理

### 镜像选择策略（两个脚本相同）

```
1. 测试内网镜像 (mirrors.tencentyun.com)
   ✓ 可用 → 使用内网（腾讯云服务器最快，免流量费）
   ✗ 不可用 ↓

2. 测试外网镜像 (mirrors.cloud.tencent.com)
   ✓ 可用 → 使用外网
   ✗ 不可用 → 报错退出

3. 下载并配置仓库
4. 安装软件包
```

### setup-rocky-mirrors.sh 详细流程

1. **环境检查**
   - 检查 root 权限
   - 验证 Rocky Linux 9.x

2. **备份配置**
   - 备份所有 `/etc/yum.repos.d/[Rr]ocky*.repo` 文件
   - 备份目录：`/etc/yum.repos.d/backup-YYYYMMDD-HHMMSS/`

3. **配置镜像**
   - 注释掉 `mirrorlist=` 行
   - 启用并替换 `baseurl=` 为腾讯云镜像
   - 同时配置 EPEL（如果存在）

4. **更新缓存**
   ```bash
   dnf clean all
   rm -rf /var/cache/dnf
   dnf makecache
   ```

5. **验证配置**
   - 测试仓库连接
   - 显示可用仓库列表

### docker.sh 详细流程

1. **环境准备**
   - 检查 root 权限
   - 验证 Rocky Linux 9.x
   - 移除旧版本 Docker

2. **安装依赖**
   ```bash
   dnf install -y dnf-plugins-core yum-utils \
                  device-mapper-persistent-data lvm2 curl wget
   ```

3. **配置 Docker 仓库**
   - 测试腾讯云镜像可用性（内网优先）
   - 下载官方 `docker-ce.repo`
   - 替换为腾讯云镜像 URL
   - 刷新 DNF 缓存

4. **安装 Docker**
   ```bash
   dnf install -y docker-ce docker-ce-cli containerd.io \
                  docker-buildx-plugin docker-compose-plugin
   ```

5. **启动服务**
   ```bash
   systemctl start docker
   systemctl enable docker
   ```

6. **验证安装**
   - 检查版本信息
   - 运行 `hello-world` 测试容器

## 📝 参考

- **Dockerfile 参考**：`/Users/martinadamsdev/workspace/crew-service-backend/Dockerfile`
- **腾讯云官方文档**：https://www.tencentcloud.com/zh/document/product/213/8623
- **Docker CE 镜像说明**：https://mirrors.tencent.com/help/docker-ce.html
- **Rocky Linux 官方文档**：https://docs.rockylinux.org/

## 🔧 镜像地址汇总

### 腾讯云镜像地址

| 服务 | 内网地址 | 外网地址 |
|------|---------|---------|
| Rocky Linux 基础仓库 | `http://mirrors.tencentyun.com/rocky/` | `https://mirrors.cloud.tencent.com/rocky/` |
| Docker CE | `http://mirrors.tencentyun.com/docker-ce/` | `https://mirrors.cloud.tencent.com/docker-ce/` |
| EPEL | `http://mirrors.tencentyun.com/epel/` | `https://mirrors.cloud.tencent.com/epel/` |
| PyPI | `http://mirrors.tencentyun.com/pypi/simple/` | `https://mirrors.cloud.tencent.com/pypi/simple/` |
| Debian/Ubuntu | `http://mirrors.tencentyun.com/debian/` | `https://mirrors.cloud.tencent.com/debian/` |

### 何时使用内网地址？

- ✅ 服务器托管在腾讯云
- ✅ 可以访问 `mirrors.tencentyun.com`
- ✅ 速度更快（通常 > 100MB/s）
- ✅ 免流量费用

### 何时使用外网地址？

- ✅ 服务器不在腾讯云
- ✅ 内网地址不可用
- ✅ 仍然比官方源快（中国境内）

## 🐛 故障排除

### 问题 1：脚本提示权限不足

**错误信息：**
```
[ERROR] This script must be run as root or with sudo
```

**解决方法：**
```bash
sudo bash setup-rocky-mirrors.sh
# 或
sudo bash docker.sh
```

### 问题 2：镜像不可用

**错误信息：**
```
[ERROR] Both Tencent Cloud mirrors are unavailable
```

**可能原因：**
- 网络连接问题
- 防火墙阻止连接
- 腾讯云镜像服务临时故障

**解决方法：**
```bash
# 测试网络连接
ping mirrors.cloud.tencent.com
curl -I https://mirrors.cloud.tencent.com/rocky/

# 检查防火墙
sudo firewall-cmd --list-all

# 临时禁用防火墙测试
sudo systemctl stop firewalld
```

### 问题 3：Docker 安装失败

**可能原因：**
- 系统仓库未配置正确
- 依赖包缺失
- 与现有容器运行时冲突

**解决方法：**
```bash
# 1. 先配置系统镜像源
sudo bash setup-rocky-mirrors.sh

# 2. 手动移除冲突的包
sudo dnf remove -y podman buildah

# 3. 重新运行 Docker 安装脚本
sudo bash docker.sh
```

### 问题 4：恢复原有配置

**如果需要恢复到官方镜像源：**

```bash
# 查找备份目录
ls -la /etc/yum.repos.d/backup-*

# 恢复备份（替换为实际的备份目录）
sudo cp /etc/yum.repos.d/backup-20251118-132405/*.repo /etc/yum.repos.d/

# 清理缓存
sudo dnf clean all
sudo dnf makecache
```

## 📊 性能对比

### 下载速度对比（中国境内腾讯云服务器）

| 镜像源 | 下载速度 | ping 延迟 |
|--------|---------|----------|
| 官方源 (`dl.rockylinux.org`) | 500 KB/s - 2 MB/s | 200-300ms |
| 腾讯云内网 (`mirrors.tencentyun.com`) | 50-200 MB/s | < 1ms |
| 腾讯云外网 (`mirrors.cloud.tencent.com`) | 10-50 MB/s | 5-20ms |

### Docker 安装时间对比

| 配置 | 安装时间 |
|------|---------|
| 使用官方源 | 15-30 分钟（可能超时失败）|
| 使用腾讯云外网镜像 | 2-5 分钟 |
| 使用腾讯云内网镜像 | 30-60 秒 |

## ✅ 验证安装

### 验证系统镜像源

```bash
# 查看仓库配置
cat /etc/yum.repos.d/rocky.repo | grep baseurl

# 应该显示类似：
# baseurl=http://mirrors.tencentyun.com/rocky/$releasever/BaseOS/$basearch/os/

# 测试软件包安装
sudo dnf install -y vim

# 查看仓库列表
dnf repolist
```

### 验证 Docker 安装

```bash
# 检查 Docker 版本
docker --version
docker compose version

# 检查服务状态
sudo systemctl status docker

# 运行测试容器
docker run --rm hello-world

# 查看 Docker 信息
docker info

# 测试构建（使用腾讯云 PyPI 镜像）
cat > Dockerfile.test <<'EOF'
FROM python:3.13-slim
RUN sed -i 's/deb.debian.org/mirrors.cloud.tencent.com/g' /etc/apt/sources.list.d/debian.sources
RUN pip config set global.index-url https://mirrors.cloud.tencent.com/pypi/simple/
RUN pip install requests
EOF

docker build -f Dockerfile.test -t test:latest .
```

## 📖 进阶使用

### 配置 Docker 镜像加速器

编辑 `/etc/docker/daemon.json`：

```bash
sudo tee /etc/docker/daemon.json <<EOF
{
  "registry-mirrors": [
    "https://mirror.ccs.tencentyun.com"
  ],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
EOF

# 重启 Docker
sudo systemctl daemon-reload
sudo systemctl restart docker

# 验证配置
docker info | grep -A 1 "Registry Mirrors"
```

### 添加用户到 docker 组（免 sudo）

```bash
# 添加当前用户
sudo usermod -aG docker $USER

# 重新登录或运行
newgrp docker

# 测试（无需 sudo）
docker ps
```

### 定期更新系统

```bash
# 更新所有软件包
sudo dnf update -y

# 仅更新安全补丁
sudo dnf update --security -y

# 自动清理旧内核
sudo dnf remove $(dnf repoquery --installonly --latest-limit=-1 -q)
```

## 🎯 一键部署脚本

如果需要在多台服务器上快速部署，可以创建一个组合脚本：

```bash
#!/bin/bash
# all-in-one-setup.sh

set -e

echo "==> Step 1: Configure Rocky Linux mirrors"
bash setup-rocky-mirrors.sh

echo "==> Step 2: Install Docker CE"
bash docker.sh

echo "==> Step 3: Configure Docker mirror registry"
cat > /etc/docker/daemon.json <<EOF
{
  "registry-mirrors": ["https://mirror.ccs.tencentyun.com"]
}
EOF

systemctl daemon-reload
systemctl restart docker

echo "==> All done! Rocky Linux is ready for production."
docker info
```

## 📄 许可证

MIT License

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

**最后更新时间**：2025-11-18
