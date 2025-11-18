# GitLab 身份认证配置总览

本文档汇总了 GitLab 支持的所有身份认证方式,帮助你选择和配置适合的登录方案。

## 🔐 支持的认证方式

| 认证方式 | 用途 | 配置难度 | 推荐场景 |
|---------|------|---------|---------|
| **用户名/密码** | GitLab 内置账户 | ⭐ 简单 | 小团队、测试环境 |
| **飞书 OAuth** | 飞书账号登录 | ⭐⭐ 中等 | 使用飞书的企业 |
| **微信扫码** | 企业微信登录 | ⭐⭐ 中等 | 使用企业微信的团队 |
| **LDAP** | 企业统一认证 | ⭐⭐⭐ 复杂 | 大型企业、已有LDAP |
| **SAML** | 企业SSO | ⭐⭐⭐ 复杂 | 企业级SSO需求 |
| **GitHub OAuth** | GitHub 账号 | ⭐⭐ 中等 | 开源项目、GitHub用户 |
| **Google OAuth** | Google 账号 | ⭐⭐ 中等 | 国际团队 |

## 🚀 快速开始

### 方案 1: 飞书 OAuth 登录 (推荐)

**适用场景:**
- 公司使用飞书办公
- 需要快速集成单点登录
- 无需复杂的 LDAP 配置

**配置步骤:**
1. 阅读配置文档: [FEISHU-OAUTH.md](FEISHU-OAUTH.md)
2. 在飞书开放平台创建应用
3. 配置环境变量并重启 GitLab

**配置时间:** 约 15 分钟

### 方案 2: 微信扫码登录

**适用场景:**
- 公司使用企业微信
- 员工习惯使用微信
- 需要移动端扫码登录

**配置步骤:**
1. 阅读配置文档: [WECHAT-OAUTH.md](WECHAT-OAUTH.md)
2. 在企业微信创建自建应用
3. 配置环境变量并重启 GitLab

**配置时间:** 约 15 分钟

### 方案 3: LDAP 集成

**适用场景:**
- 公司有 Active Directory 或 LDAP 服务器
- 需要集中管理用户权限
- 要求统一的企业身份认证

**配置步骤:**
1. 阅读配置文档: [LDAP.md](LDAP.md)
2. 准备 LDAP 服务器信息
3. 配置环境变量并重启 GitLab

**配置时间:** 约 30 分钟

### 方案 4: 混合认证 (推荐)

**同时启用多种认证方式:**

```bash
# .env 文件
# 飞书 OAuth
FEISHU_OAUTH_ENABLED=true

# 微信扫码
WECHAT_OAUTH_ENABLED=true

# LDAP
LDAP_ENABLED=true
```

用户可以选择任意方式登录。

## 📋 配置对比

### OAuth vs LDAP

| 特性 | OAuth (飞书/微信) | LDAP |
|------|------------------|------|
| **配置复杂度** | 低 | 中等 |
| **用户体验** | 优秀 (扫码/一键登录) | 一般 (用户名密码) |
| **集成难度** | 简单 | 需要 LDAP 知识 |
| **用户同步** | 自动 | 需要配置 |
| **权限管理** | 基于 OAuth | 基于 LDAP 组 |
| **离线访问** | 需要在线认证 | 支持缓存 |
| **适用场景** | 中小企业、SaaS | 大型企业、本地部署 |

### 推荐组合

**小型团队 (< 50人):**
```
飞书 OAuth + 用户名密码
```

**中型企业 (50-500人):**
```
飞书 OAuth + 微信扫码 + LDAP
```

**大型企业 (> 500人):**
```
LDAP + SAML + 用户名密码
```

## 🔧 配置文件位置

所有认证配置集中在以下文件:

```
gitlab/
├── .env                    # 环境变量配置
├── docker-compose.yml      # Docker Compose 配置
└── docs/                   # 详细文档
    ├── FEISHU-OAUTH.md    # 飞书 OAuth 配置
    ├── WECHAT-OAUTH.md    # 微信扫码配置
    ├── LDAP.md            # LDAP 配置
    └── AUTHENTICATION.md  # 本文档
```

## 🎯 配置示例

### 仅飞书 OAuth

```bash
# .env
FEISHU_OAUTH_ENABLED=true
FEISHU_APP_ID=cli_xxxxx
FEISHU_APP_SECRET=xxxxx
FEISHU_OAUTH_NAME=飞书登录
```

### 飞书 + 微信

```bash
# .env
FEISHU_OAUTH_ENABLED=true
FEISHU_APP_ID=cli_xxxxx
FEISHU_APP_SECRET=xxxxx

WECHAT_OAUTH_ENABLED=true
WECHAT_APP_ID=ww_xxxxx
WECHAT_APP_SECRET=xxxxx
```

### LDAP + OAuth

```bash
# .env
# LDAP 配置
LDAP_ENABLED=true
LDAP_HOST=ldap.feishu.cn
LDAP_PORT=636
LDAP_METHOD=ssl

# 飞书 OAuth
FEISHU_OAUTH_ENABLED=true
FEISHU_APP_ID=cli_xxxxx
FEISHU_APP_SECRET=xxxxx
```

## 🔐 安全最佳实践

### 1. 多因素认证 (2FA)

启用 2FA 增强安全性:

```ruby
# docker-compose.yml
gitlab_rails['require_two_factor_authentication'] = true
gitlab_rails['two_factor_grace_period'] = 48  # 48小时宽限期
```

### 2. 密码策略

配置强密码策略:

```ruby
gitlab_rails['password_authentication_enabled_for_web'] = true
gitlab_rails['password_minimum_length'] = 12
gitlab_rails['password_number_required'] = true
gitlab_rails['password_symbol_required'] = true
```

### 3. 会话超时

配置会话超时:

```ruby
gitlab_rails['session_expire_delay'] = 10080  # 7天 (分钟)
```

### 4. IP 白名单

限制管理员登录 IP:

```ruby
gitlab_rails['rack_attack_git_basic_auth'] = {
  'enabled' => true,
  'ip_whitelist' => ["127.0.0.1", "192.168.1.0/24"]
}
```

## 📊 用户管理

### 查看所有用户

```bash
# 进入 Rails Console
docker exec -it gitlab gitlab-rails console

# 统计各类用户
User.count                          # 总用户数
User.where(provider: 'ldapmain').count  # LDAP用户
Identity.where(provider: 'feishu').count  # 飞书用户
```

### 批量激活用户

```bash
# 激活所有待激活用户
docker exec gitlab gitlab-rails runner "User.where(state: 'blocked').each { |u| u.activate }"
```

### 用户审核

在 GitLab 管理后台:
1. 进入 **Admin Area** → **Users**
2. 选择 **Pending approval**
3. 审核新用户

## 🔄 用户同步

### LDAP 同步

```bash
# 手动同步
docker exec gitlab gitlab-rake gitlab:ldap:check

# 定时同步 (在 docker-compose.yml 中配置)
gitlab_rails['ldap_sync_worker_cron'] = "30 1 * * *"  # 每天1:30
```

### OAuth 用户信息同步

```yaml
# docker-compose.yml
gitlab_rails['omniauth_sync_email_from_provider'] = 'feishu'
gitlab_rails['omniauth_sync_profile_from_provider'] = ['feishu', 'wechat_work']
gitlab_rails['omniauth_sync_profile_attributes'] = ['email', 'name']
```

## 🧪 测试认证

### 1. 测试 OAuth 登录

1. 访问: `https://code.sky-flux.cn/users/sign_in`
2. 点击 OAuth 登录按钮
3. 完成授权流程
4. 验证登录成功

### 2. 测试 LDAP 登录

```bash
# 使用 LDAP 测试工具
docker exec gitlab gitlab-rake gitlab:ldap:check

# 测试特定用户
docker exec gitlab gitlab-rails runner "Gitlab::Auth::Ldap::User.find_by_uid('username', 'ldapmain')"
```

### 3. 测试用户名密码登录

直接在登录页面输入GitLab账户密码。

## 🔍 故障排查

### OAuth 登录失败

**检查步骤:**
1. 验证 App ID 和 Secret 是否正确
2. 检查回调 URL 配置
3. 查看 GitLab 日志: `docker logs gitlab | grep -i oauth`
4. 查看浏览器控制台错误

### LDAP 连接失败

**检查步骤:**
1. 测试 LDAP 连接: `docker exec gitlab gitlab-rake gitlab:ldap:check`
2. 检查 Bind DN 和密码
3. 验证网络连通性
4. 查看日志: `docker logs gitlab | grep -i ldap`

### 用户无法登录

**可能原因:**
- 用户被阻止或锁定
- 账户等待审核
- OAuth/LDAP 配置错误

**解决方案:**
```bash
# 检查用户状态
docker exec gitlab gitlab-rails runner "p User.find_by_username('username')"

# 激活用户
docker exec gitlab gitlab-rails runner "User.find_by_username('username').activate"
```

## 📝 配置检查清单

### OAuth 配置清单

- [ ] 在第三方平台创建应用
- [ ] 获取 App ID 和 Secret
- [ ] 配置回调 URL
- [ ] 在 `.env` 中添加配置
- [ ] 重启 GitLab
- [ ] 测试登录
- [ ] 验证用户信息同步

### LDAP 配置清单

- [ ] 准备 LDAP 服务器信息
- [ ] 创建 LDAP 服务账户
- [ ] 测试 LDAP 连接
- [ ] 在 `.env` 中添加配置
- [ ] 重启 GitLab
- [ ] 运行 LDAP 检查
- [ ] 测试用户登录
- [ ] 配置定时同步

## 🔗 相关文档

### 内部文档
- [飞书 OAuth 配置](FEISHU-OAUTH.md)
- [微信扫码配置](WECHAT-OAUTH.md)
- [LDAP 配置](LDAP.md)
- [飞书 SMTP 配置](FEISHU-SMTP.md)

### 官方文档
- [GitLab OmniAuth](https://docs.gitlab.com/ee/integration/omniauth.html)
- [GitLab LDAP](https://docs.gitlab.com/ee/administration/auth/ldap/)
- [GitLab SAML](https://docs.gitlab.com/ee/integration/saml.html)

## 🆘 获取帮助

遇到问题时:

1. **查看日志**
   ```bash
   docker logs -f gitlab
   ```

2. **检查配置**
   ```bash
   docker exec gitlab grep -i omniauth /etc/gitlab/gitlab.rb
   docker exec gitlab grep -i ldap /etc/gitlab/gitlab.rb
   ```

3. **运行诊断**
   ```bash
   docker exec gitlab gitlab-rake gitlab:env:info
   docker exec gitlab gitlab-rake gitlab:check
   ```

4. **参考文档**
   - 查看对应认证方式的详细文档
   - 参考 GitLab 官方文档
   - 搜索类似问题的解决方案

## 📈 认证方案选择建议

### 场景 1: 初创公司 (< 20人)

**推荐方案:**
```
用户名密码 + 飞书 OAuth
```

**理由:**
- 配置简单
- 成本低
- 满足基本需求

### 场景 2: 成长型公司 (20-100人)

**推荐方案:**
```
飞书 OAuth + 微信扫码 + 2FA
```

**理由:**
- 多种登录方式
- 提升安全性
- 改善用户体验

### 场景 3: 中大型企业 (100-1000人)

**推荐方案:**
```
LDAP + 飞书 OAuth + SAML + 2FA
```

**理由:**
- 集中管理
- 统一认证
- 企业级安全

### 场景 4: 大型集团 (> 1000人)

**推荐方案:**
```
LDAP + SAML + 多OAuth提供商 + 强制2FA
```

**理由:**
- 多租户支持
- 企业SSO
- 高级安全控制

---

选择适合你团队的认证方案,开始使用 GitLab! 🚀
