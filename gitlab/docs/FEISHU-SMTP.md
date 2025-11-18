# GitLab 飞书邮箱 SMTP 配置指南

本文档说明如何为 GitLab 配置飞书（Feishu/Lark）企业邮箱的 SMTP 服务。

## 📧 飞书邮箱 SMTP 信息

| 配置项 | 值 |
|--------|-----|
| SMTP 地址 | `smtp.feishu.cn` |
| SMTP 端口（STARTTLS）| `587` (推荐) |
| SMTP 端口（SSL）| `465` |
| IMAP 地址 | `imap.feishu.cn` |
| IMAP 端口（SSL）| `993` |
| 认证方式 | `login` |

## 🔧 配置步骤

### 1. 在飞书管理后台获取邮箱凭据

#### 1.1 登录飞书管理后台

访问: [https://feishu.cn/admin](https://feishu.cn/admin)

#### 1.2 创建或配置企业邮箱

1. 进入 **工作台** → **邮箱**
2. 确保已为 GitLab 创建邮箱账户（例如: `gitlab@sky-flux.cn`）
3. 为该邮箱设置密码或生成应用专用密码

### 2. 配置 GitLab 环境变量

编辑 `gitlab/.env` 文件:

```bash
cd gitlab
vim .env
```

#### 2.1 使用 STARTTLS (端口 587) - 推荐

```bash
# 邮件配置 (SMTP) - 飞书邮箱
SMTP_ENABLED=true
SMTP_ADDRESS=smtp.feishu.cn
SMTP_PORT=587
SMTP_USER_NAME=gitlab@sky-flux.cn
SMTP_PASSWORD=your-feishu-password
SMTP_DOMAIN=sky-flux.cn
SMTP_AUTHENTICATION=login
SMTP_ENABLE_STARTTLS_AUTO=true
SMTP_TLS=false
```

#### 2.2 使用 SSL/TLS (端口 465) - 备选方案

```bash
# 邮件配置 (SMTP) - 飞书邮箱 (SSL)
SMTP_ENABLED=true
SMTP_ADDRESS=smtp.feishu.cn
SMTP_PORT=465
SMTP_USER_NAME=gitlab@sky-flux.cn
SMTP_PASSWORD=your-feishu-password
SMTP_DOMAIN=sky-flux.cn
SMTP_AUTHENTICATION=login
SMTP_ENABLE_STARTTLS_AUTO=false
SMTP_TLS=true
```

### 3. 重启 GitLab 服务

```bash
# 方法 1: 使用 Makefile
make restart

# 方法 2: 使用 Docker Compose
docker-compose restart gitlab

# 方法 3: 仅重新配置 GitLab
docker exec gitlab gitlab-ctl reconfigure
```

### 4. 测试邮件配置

#### 4.1 通过 Rails Console 测试

```bash
# 进入 GitLab Rails Console
docker exec -it gitlab gitlab-rails console

# 在 Console 中执行
Notify.test_email('your-test-email@example.com', 'Test Subject', 'Test Body').deliver_now

# 退出
exit
```

#### 4.2 通过 Makefile 测试

```bash
# 需要先修改 Makefile 中的测试邮箱地址
make test-smtp
```

#### 4.3 通过 GitLab UI 测试

1. 登录 GitLab: `https://code.sky-flux.cn`
2. 进入 **Admin Area** → **Settings** → **Email**
3. 点击 **Send test email**

## 🔍 故障排查

### 问题 1: 无法连接到 SMTP 服务器

**错误信息:**
```
Connection refused - connect(2) for "smtp.feishu.cn" port 587
```

**解决方案:**

1. **检查网络连接**
```bash
# 测试端口连通性
docker exec gitlab telnet smtp.feishu.cn 587
# 或
docker exec gitlab nc -zv smtp.feishu.cn 587
```

2. **检查防火墙规则**
```bash
# 确保允许出站连接到 587/465 端口
sudo firewall-cmd --list-all
```

3. **检查 DNS 解析**
```bash
docker exec gitlab nslookup smtp.feishu.cn
```

### 问题 2: 认证失败

**错误信息:**
```
535 Authentication failed
```

**解决方案:**

1. **确认邮箱账户和密码正确**
   - 检查 `.env` 文件中的 `SMTP_USER_NAME` 和 `SMTP_PASSWORD`
   - 某些企业邮箱需要使用应用专用密码而不是账户密码

2. **验证邮箱账户状态**
   - 登录飞书管理后台确认邮箱账户处于激活状态
   - 确认该邮箱账户允许 SMTP 访问

3. **检查认证方式**
   - 确保 `SMTP_AUTHENTICATION=login`

### 问题 3: TLS/SSL 证书错误

**错误信息:**
```
SSL_connect returned=1 errno=0 state=error: certificate verify failed
```

**解决方案:**

1. **更新 CA 证书**
```bash
docker exec gitlab update-ca-certificates
```

2. **临时禁用 SSL 验证**（仅用于测试，不推荐生产环境）

编辑 `docker-compose.yml`，在 `GITLAB_OMNIBUS_CONFIG` 中添加:
```ruby
gitlab_rails['smtp_enable_starttls_auto'] = true
gitlab_rails['smtp_openssl_verify_mode'] = 'none'
```

### 问题 4: 邮件发送超时

**错误信息:**
```
Net::ReadTimeout
```

**解决方案:**

1. **增加超时时间**

在 `docker-compose.yml` 的 `GITLAB_OMNIBUS_CONFIG` 中添加:
```ruby
gitlab_rails['smtp_read_timeout'] = 60
gitlab_rails['smtp_open_timeout'] = 60
```

2. **检查网络延迟**
```bash
docker exec gitlab ping smtp.feishu.cn
```

## 📋 完整配置示例

### docker-compose.yml 中的配置

如果需要更细粒度的控制，可以在 `docker-compose.yml` 中直接配置:

```yaml
GITLAB_OMNIBUS_CONFIG: |
  external_url 'https://code.sky-flux.cn'

  # 飞书 SMTP 配置
  gitlab_rails['smtp_enable'] = true
  gitlab_rails['smtp_address'] = "smtp.feishu.cn"
  gitlab_rails['smtp_port'] = 587
  gitlab_rails['smtp_user_name'] = "gitlab@sky-flux.cn"
  gitlab_rails['smtp_password'] = "your-password"
  gitlab_rails['smtp_domain'] = "sky-flux.cn"
  gitlab_rails['smtp_authentication'] = "login"
  gitlab_rails['smtp_enable_starttls_auto'] = true
  gitlab_rails['smtp_tls'] = false
  gitlab_rails['smtp_openssl_verify_mode'] = 'peer'

  # 发件人信息
  gitlab_rails['gitlab_email_from'] = 'gitlab@sky-flux.cn'
  gitlab_rails['gitlab_email_display_name'] = 'GitLab'
  gitlab_rails['gitlab_email_reply_to'] = 'noreply@sky-flux.cn'

  # 邮件通知设置
  gitlab_rails['gitlab_email_enabled'] = true
```

## 🔐 安全建议

### 1. 使用应用专用密码

飞书支持为应用生成专用密码，推荐使用应用专用密码而不是账户主密码。

### 2. 限制邮箱权限

为 GitLab 创建专用邮箱账户，仅授予必要的发送权限。

### 3. 加密存储密码

`.env` 文件包含敏感信息，确保:
- 不要提交到 Git 仓库（已在 `.gitignore` 中）
- 设置适当的文件权限: `chmod 600 .env`

```bash
chmod 600 gitlab/.env
```

### 4. 启用邮件日志

在 `docker-compose.yml` 中启用邮件日志以便调试:

```ruby
gitlab_rails['smtp_enable'] = true
gitlab_rails['smtp_debug'] = true  # 仅在调试时启用
```

查看邮件日志:
```bash
docker exec gitlab tail -f /var/log/gitlab/gitlab-rails/production.log | grep -i smtp
```

## 📧 邮件通知配置

### 配置发件人信息

编辑 `.env` 文件后，GitLab 会自动使用以下配置:

- **发件人地址**: `SMTP_USER_NAME` (gitlab@sky-flux.cn)
- **发件人名称**: "GitLab"
- **回复地址**: `SMTP_USER_NAME`

### 自定义发件人名称

如需自定义，在 `docker-compose.yml` 中添加:

```ruby
gitlab_rails['gitlab_email_display_name'] = 'Sky-Flux GitLab'
gitlab_rails['gitlab_email_subject_suffix'] = ' | Sky-Flux'
```

## 🧪 验证配置

### 1. 检查 GitLab 邮件配置

```bash
docker exec gitlab gitlab-rake gitlab:env:info | grep -i email
```

### 2. 发送测试邮件

```bash
docker exec -it gitlab gitlab-rails console

# 在 Rails Console 中
ActionMailer::Base.delivery_method
ActionMailer::Base.smtp_settings

# 发送测试邮件
Notify.test_email('test@example.com', 'Test', 'This is a test').deliver_now
```

### 3. 检查邮件队列

```bash
docker exec gitlab gitlab-rails runner "puts Sidekiq::Queue.new('mailers').size"
```

## 📚 相关文档

- [飞书邮箱官方文档](https://www.feishu.cn/hc/zh-CN/articles/360049067822)
- [GitLab SMTP 配置文档](https://docs.gitlab.com/omnibus/settings/smtp.html)
- [GitLab 邮件通知设置](https://docs.gitlab.com/ee/administration/email.html)

## 🆘 获取帮助

如果遇到问题:

1. 查看 GitLab 日志: `docker logs gitlab`
2. 查看邮件日志: `docker exec gitlab tail -f /var/log/gitlab/gitlab-rails/production.log`
3. 检查 SMTP 配置: `docker exec gitlab cat /etc/gitlab/gitlab.rb | grep smtp`
4. 联系飞书技术支持

---

配置完成后，GitLab 将能够发送以下类型的邮件:

- 用户注册确认
- 密码重置
- Issue/MR 通知
- Pipeline 状态通知
- 安全警报
- 系统通知
