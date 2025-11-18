# GitLab 飞书 OAuth 登录配置指南

本文档说明如何配置 GitLab 的飞书（Feishu/Lark）OAuth 登录功能,允许用户使用飞书账号登录 GitLab。

## 📋 前提条件

- 拥有飞书企业管理员权限
- GitLab 已部署并可访问
- 域名已配置 HTTPS

## 🔧 配置步骤

### 1. 在飞书开放平台创建应用

#### 1.1 登录飞书开放平台

访问: [https://open.feishu.cn/app](https://open.feishu.cn/app)

#### 1.2 创建企业自建应用

1. 点击 **创建企业自建应用**
2. 填写应用信息:
   - **应用名称**: GitLab (或自定义)
   - **应用描述**: GitLab OAuth 登录
   - **应用图标**: 上传 GitLab logo (可选)
3. 点击 **创建**

#### 1.3 获取应用凭证

创建应用后,在应用详情页面获取:

- **App ID** (应用ID)
- **App Secret** (应用密钥)

**保存这些凭证,稍后配置时使用**

#### 1.4 配置重定向 URL

1. 在应用管理页面,找到 **安全设置** → **重定向 URL**
2. 添加以下 URL:

```
https://code.sky-flux.cn/users/auth/feishu/callback
```

替换 `code.sky-flux.cn` 为你的实际域名

#### 1.5 配置权限

在 **权限管理** 页面,添加以下权限:

**必需权限:**
- `contact:user.base:readonly` - 获取用户基本信息
- `contact:user.email:readonly` - 获取用户邮箱

**可选权限:**
- `contact:user.phone:readonly` - 获取用户手机号
- `contact:user.employee_id:readonly` - 获取员工工号

#### 1.6 发布应用

1. 完成所有配置后,点击 **版本管理与发布**
2. 创建版本并提交审核
3. 审核通过后,发布应用到企业

### 2. 配置 GitLab

#### 2.1 编辑环境变量

编辑 `gitlab/.env` 文件:

```bash
cd gitlab
vim .env
```

添加或修改以下配置:

```bash
# 飞书 OAuth 登录
FEISHU_OAUTH_ENABLED=true
FEISHU_APP_ID=cli_xxxxxxxxxxxxxx
FEISHU_APP_SECRET=xxxxxxxxxxxxxxxxxxxxxxxx
FEISHU_OAUTH_NAME=飞书登录
```

**配置说明:**
- `FEISHU_OAUTH_ENABLED`: 启用飞书 OAuth (`true` 或 `false`)
- `FEISHU_APP_ID`: 从飞书开放平台获取的 App ID
- `FEISHU_APP_SECRET`: 从飞书开放平台获取的 App Secret
- `FEISHU_OAUTH_NAME`: 登录按钮显示的文字

#### 2.2 重启 GitLab

```bash
# 方法 1: 使用 Makefile
make restart

# 方法 2: 使用 Docker Compose
docker-compose restart gitlab

# 方法 3: 仅重新配置
docker exec gitlab gitlab-ctl reconfigure
```

#### 2.3 验证配置

```bash
# 检查 GitLab 配置
docker exec gitlab grep -i omniauth /etc/gitlab/gitlab.rb | grep -v "^#"

# 查看日志
docker logs gitlab | grep -i omniauth
```

### 3. 测试登录

#### 3.1 访问 GitLab 登录页面

访问: `https://code.sky-flux.cn/users/sign_in`

你应该看到:
- 标准的用户名/密码登录表单
- **飞书登录** 按钮

#### 3.2 使用飞书登录

1. 点击 **飞书登录** 按钮
2. 跳转到飞书授权页面
3. 使用飞书账号登录并授权
4. 自动跳转回 GitLab 并完成登录

#### 3.3 首次登录

首次使用飞书登录时:
- GitLab 会自动创建新用户账户
- 用户名来自飞书账号
- 邮箱来自飞书账号
- 可以在 GitLab 设置中修改个人信息

## 🔐 安全配置

### 1. 限制自动创建用户

如果不希望任何飞书用户都能登录,可以配置手动审核:

编辑 `docker-compose.yml`:

```yaml
gitlab_rails['omniauth_block_auto_created_users'] = true
```

启用后:
- 用户首次登录后需要管理员手动激活
- 管理员在 **Admin Area** → **Users** 中审核新用户

### 2. 禁用自动关联账户

如果不希望自动关联已有的 GitLab 账户:

编辑 `docker-compose.yml`:

```yaml
gitlab_rails['omniauth_auto_link_user'] = []
```

启用后:
- 飞书账号和 GitLab 账号需要手动关联
- 用户需要先登录 GitLab,然后在设置中关联飞书账号

### 3. 限制允许的域名

如果只允许特定域名的邮箱:

编辑 `docker-compose.yml`,在 `GITLAB_OMNIBUS_CONFIG` 中添加:

```ruby
gitlab_rails['omniauth_allow_single_sign_on'] = ['feishu']
gitlab_rails['omniauth_sync_email_from_provider'] = 'feishu'
gitlab_rails['omniauth_sync_profile_from_provider'] = ['feishu']
gitlab_rails['omniauth_sync_profile_attributes'] = ['email']
```

## 🔧 高级配置

### 1. 自定义登录按钮

修改 `.env` 文件:

```bash
FEISHU_OAUTH_NAME=使用飞书账号登录
```

### 2. 配置用户属性映射

在 `docker-compose.yml` 中添加:

```yaml
gitlab_rails['omniauth_providers'] = [
  {
    name: 'feishu',
    label: '飞书登录',
    app_id: '${FEISHU_APP_ID}',
    app_secret: '${FEISHU_APP_SECRET}',
    args: {
      scope: 'contact:user.base:readonly contact:user.email:readonly',
      sync_profile_from_provider: true,
      sync_profile_attributes: ['email', 'name', 'username']
    }
  }
]
```

### 3. 配置多个 OAuth 提供商

GitLab 支持同时配置多个 OAuth 提供商:

```bash
# .env 文件
FEISHU_OAUTH_ENABLED=true
WECHAT_OAUTH_ENABLED=true
```

登录页面会显示所有启用的 OAuth 按钮。

### 4. 强制 OAuth 登录

如果希望禁用密码登录,仅允许 OAuth:

在 `docker-compose.yml` 中添加:

```ruby
gitlab_rails['omniauth_allow_bypass_two_factor'] = []
gitlab_rails['omniauth_external_providers'] = ['feishu']
```

**注意**: 建议保留至少一个管理员账户的密码登录,以防 OAuth 服务故障。

## 🔍 故障排查

### 问题 1: 登录页面没有飞书登录按钮

**可能原因:**
1. `FEISHU_OAUTH_ENABLED` 未设置为 `true`
2. GitLab 未重启或重新配置

**解决方案:**

```bash
# 检查环境变量
cat gitlab/.env | grep FEISHU

# 重启 GitLab
docker-compose restart gitlab

# 清除浏览器缓存
```

### 问题 2: 点击登录按钮后报错 404

**可能原因:**
- 飞书应用的重定向 URL 配置错误

**解决方案:**

1. 检查飞书开放平台的重定向 URL 配置:
```
https://code.sky-flux.cn/users/auth/feishu/callback
```

2. 确保域名和协议完全匹配

### 问题 3: 授权后跳转失败

**错误信息:**
```
Could not authenticate you from Feishu
```

**可能原因:**
1. App ID 或 App Secret 错误
2. 权限配置不正确
3. 应用未发布

**解决方案:**

1. **验证凭证**:
```bash
# 检查 .env 文件
cat gitlab/.env | grep FEISHU_APP_ID
cat gitlab/.env | grep FEISHU_APP_SECRET
```

2. **检查权限**:
   - 确保已添加 `contact:user.base:readonly` 权限
   - 确保已添加 `contact:user.email:readonly` 权限
   - 确保应用已发布到企业

3. **查看详细日志**:
```bash
docker logs gitlab | grep -i omniauth
docker exec gitlab tail -f /var/log/gitlab/gitlab-rails/production.log | grep -i omniauth
```

### 问题 4: 邮箱冲突

**错误信息:**
```
Email has already been taken
```

**原因:**
飞书账号的邮箱已被其他 GitLab 账户使用

**解决方案:**

**选项 1: 关联已有账户**
1. 使用原 GitLab 账户登录
2. 进入 **Settings** → **Account**
3. 在 **Social sign-in** 部分关联飞书账号

**选项 2: 修改已有账户邮箱**
1. 登录已有的 GitLab 账户
2. 修改邮箱为其他地址
3. 重新使用飞书登录

### 问题 5: 权限不足

**错误信息:**
```
Insufficient permissions
```

**原因:**
飞书应用权限配置不完整

**解决方案:**

1. 登录飞书开放平台
2. 进入应用管理 → 权限管理
3. 确保添加了所有必需权限
4. 重新发布应用
5. 测试登录

## 📊 用户管理

### 查看 OAuth 用户

1. 登录 GitLab 管理后台: `https://code.sky-flux.cn/admin`
2. 进入 **Users**
3. 查看用户列表中的 **Sign-in** 列,显示 `Feishu` 的为飞书登录用户

### 管理 OAuth 用户

**激活用户:**
```bash
# 进入 Rails Console
docker exec -it gitlab gitlab-rails console

# 激活指定用户
user = User.find_by(email: 'user@sky-flux.cn')
user.activate
user.save
```

**删除 OAuth 关联:**
```bash
# 进入 Rails Console
docker exec -it gitlab gitlab-rails console

# 删除 OAuth 身份
identity = Identity.find_by(provider: 'feishu', user_id: USER_ID)
identity.destroy
```

## 📝 完整配置示例

### .env 文件

```bash
# 飞书 OAuth 登录
FEISHU_OAUTH_ENABLED=true
FEISHU_APP_ID=cli_a1b2c3d4e5f6g7h8
FEISHU_APP_SECRET=1a2b3c4d5e6f7g8h9i0j1k2l3m4n5o6p
FEISHU_OAUTH_NAME=飞书登录
```

### docker-compose.yml 配置

```yaml
gitlab_rails['omniauth_enabled'] = true
gitlab_rails['omniauth_allow_single_sign_on'] = ['feishu']
gitlab_rails['omniauth_block_auto_created_users'] = false
gitlab_rails['omniauth_auto_link_user'] = ['feishu']
gitlab_rails['omniauth_providers'] = [
  {
    name: 'feishu',
    label: '飞书登录',
    app_id: 'cli_xxxxxx',
    app_secret: 'xxxxxx',
    args: {
      scope: 'contact:user.base:readonly contact:user.email:readonly'
    }
  }
]
```

## 🔗 相关链接

- [飞书开放平台](https://open.feishu.cn/)
- [飞书 OAuth 文档](https://open.feishu.cn/document/common-capabilities/sso/api/obtain-oauth2-access-token)
- [GitLab OmniAuth 文档](https://docs.gitlab.com/ee/integration/omniauth.html)

## 🆘 获取帮助

遇到问题时:

1. 查看 GitLab 日志: `docker logs -f gitlab`
2. 查看飞书开放平台的事件日志
3. 参考飞书开放平台文档
4. 联系飞书技术支持

---

配置完成后,用户可以使用飞书账号快速登录 GitLab,提升团队协作效率! 🎉
