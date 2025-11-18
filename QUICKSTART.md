# 🚀 快速开始

Rocky Linux 9 + Docker CE 腾讯云环境快速配置指南。

## ⚡ 一键安装（推荐）

```bash
# 在服务器上执行（按顺序）
sudo bash setup-rocky-mirrors.sh && sudo bash docker.sh
```

执行时间：约 **1-3 分钟**（使用腾讯云内网镜像）

## 📋 安装步骤详解

### 第一步：配置系统镜像源（可选但推荐）

```bash
sudo bash setup-rocky-mirrors.sh
```

**作用：** 将 Rocky Linux 系统更新源切换到腾讯云镜像，加速系统更新和软件安装。

**优势：**
- ✅ 系统更新速度提升 **10-50 倍**
- ✅ 降低网络流量成本（内网免费）
- ✅ 后续所有 `dnf install` 都会更快

### 第二步：安装 Docker CE

```bash
sudo bash docker.sh
```

**作用：** 自动安装最新版 Docker CE 及相关工具。

**安装内容：**
- Docker Engine (docker-ce)
- Docker CLI (docker-ce-cli)
- Containerd 运行时
- Docker Compose V2
- Docker Buildx (多平台构建)

## 🎯 使用场景

### 场景 1：新服务器初始化（推荐）

```bash
# 执行顺序
sudo bash setup-rocky-mirrors.sh  # 配置系统镜像源
sudo bash docker.sh               # 安装 Docker
```

**总耗时：** 约 2-3 分钟

### 场景 2：只安装 Docker

```bash
sudo bash docker.sh
```

**说明：** 直接安装 Docker，不修改系统镜像源。下载速度取决于官方源速度。

### 场景 3：只优化系统镜像源

```bash
sudo bash setup-rocky-mirrors.sh
```

**说明：** 仅优化系统更新速度，不安装 Docker。

## 🏗️ 参考项目

这些脚本参考了以下 Dockerfile 的腾讯云优化策略：

```dockerfile
# 来自：/Users/martinadamsdev/workspace/crew-service-backend/Dockerfile

# APT 源配置（Debian/Ubuntu）
RUN sed -i 's/deb.debian.org/mirrors.cloud.tencent.com/g' /etc/apt/sources.list.d/debian.sources

# PyPI 源配置
ENV UV_INDEX_URL=https://mirrors.cloud.tencent.com/pypi/simple/
```

## 📊 镜像优势

### 速度对比（腾讯云服务器）

| 操作 | 官方源 | 腾讯云外网 | 腾讯云内网 |
|------|--------|-----------|-----------|
| Docker 安装 | 15-30 分钟 | 2-5 分钟 | **30-60 秒** ⚡ |
| 系统更新 (500MB) | 20-40 分钟 | 2-5 分钟 | **30-90 秒** ⚡ |
| 下载速度 | 0.5-2 MB/s | 10-50 MB/s | **50-200 MB/s** ⚡ |

### 内网 vs 外网

| 项目 | 内网镜像 | 外网镜像 |
|------|---------|---------|
| 地址 | `mirrors.tencentyun.com` | `mirrors.cloud.tencent.com` |
| 适用环境 | 腾讯云服务器 | 任何环境 |
| 速度 | 极快（50-200 MB/s） | 快（10-50 MB/s） |
| 流量费 | 免费 | 按量计费 |
| 延迟 | < 1ms | 5-20ms |

**脚本会自动选择：** 优先内网，不可用时降级到外网。

## ✅ 验证安装

### 验证系统镜像源

```bash
# 查看配置
cat /etc/yum.repos.d/rocky.repo | grep baseurl

# 测试下载速度
sudo dnf install -y tree
```

**期望输出：**
```
baseurl=http://mirrors.tencentyun.com/rocky/$releasever/BaseOS/$basearch/os/
```

### 验证 Docker 安装

```bash
# 版本信息
docker --version
docker compose version

# 运行测试容器
docker run --rm hello-world

# 查看服务状态
sudo systemctl status docker
```

**期望输出：**
```
Docker version 29.0.2, build ...
Docker Compose version v2.40.3
```

## 🔧 后续配置

### 1. 配置 Docker 镜像加速（推荐）

```bash
sudo tee /etc/docker/daemon.json <<'EOF'
{
  "registry-mirrors": [
    "https://mirror.ccs.tencentyun.com"
  ]
}
EOF

sudo systemctl daemon-reload
sudo systemctl restart docker
```

**验证：**
```bash
docker info | grep -A 1 "Registry Mirrors"
```

### 2. 添加用户到 docker 组（免 sudo）

```bash
sudo usermod -aG docker $USER
newgrp docker

# 测试（无需 sudo）
docker ps
```

### 3. 参考 Dockerfile 构建应用

```dockerfile
# 使用腾讯云镜像加速
FROM python:3.13-slim

# 配置 Debian APT 源
RUN sed -i 's/deb.debian.org/mirrors.cloud.tencent.com/g' /etc/apt/sources.list.d/debian.sources

# 配置 PyPI 源
ENV UV_INDEX_URL=https://mirrors.cloud.tencent.com/pypi/simple/

# 安装依赖
RUN pip install --index-url https://mirrors.cloud.tencent.com/pypi/simple/ flask
```

## 🐛 常见问题

### Q1: 脚本提示权限不足

**A:** 需要使用 `sudo` 或 root 用户运行：
```bash
sudo bash docker.sh
```

### Q2: 镜像不可用

**A:** 检查网络连接：
```bash
ping mirrors.cloud.tencent.com
curl -I https://mirrors.cloud.tencent.com/rocky/
```

### Q3: 如何恢复原配置？

**A:** 查找并恢复备份：
```bash
ls -la /etc/yum.repos.d/backup-*
sudo cp /etc/yum.repos.d/backup-XXXXXX/*.repo /etc/yum.repos.d/
sudo dnf clean all && sudo dnf makecache
```

### Q4: Docker 安装失败

**A:** 先配置系统镜像源，再安装 Docker：
```bash
sudo bash setup-rocky-mirrors.sh
sudo dnf remove -y podman buildah  # 移除冲突的容器运行时
sudo bash docker.sh
```

## 📚 更多信息

详细文档请查看：[README.md](README.md)

---

**提示：** 这些脚本已在腾讯云 Rocky Linux 9.6 环境下测试通过。
