# GitLab 微信扫码登录配置指南

本文档说明如何配置 GitLab 的企业微信 OAuth 登录功能,允许用户通过微信扫码登录 GitLab。

## 📋 前提条件

- 拥有企业微信管理员权限
- GitLab 已部署并可访问
- 域名已配置 HTTPS

## 🔧 配置步骤

### 1. 在企业微信管理后台创建应用

#### 1.1 登录企业微信管理后台

访问: [https://work.weixin.qq.com/](https://work.weixin.qq.com/)

#### 1.2 创建自建应用

1. 进入 **应用管理** → **自建** → **创建应用**
2. 填写应用信息:
   - **应用名称**: GitLab
   - **应用简介**: GitLab 代码托管平台
   - **应用logo**: 上传 GitLab logo
3. 点击 **创建应用**

#### 1.3 获取应用凭证

在应用详情页面获取:

- **AgentId** (应用ID)
- **Secret** (应用密钥)

**保存这些凭证,稍后配置时使用**

#### 1.4 设置可见范围

1. 在应用详情页面,找到 **可见范围**
2. 选择允许使用该应用的部门或成员
3. 建议选择全公司可见

#### 1.5 配置网页授权

1. 在应用详情页面,找到 **网页授权及JS-SDK**
2. 点击 **设置可信域名**
3. 添加 GitLab 域名:

```
code.sky-flux.cn
```

**注意**: 不要包含 `https://` 或路径,只填写域名

#### 1.6 设置 OAuth2 回调地址

1. 在 **应用详情** 页面,找到 **OAuth2.0网页授权**
2. 设置授权回调域名:

```
code.sky-flux.cn
```

完整的回调 URL 为:
```
https://code.sky-flux.cn/users/auth/wechat_work/callback
```

### 2. 配置 GitLab

#### 2.1 安装企业微信 OAuth 插件

GitLab 需要使用 OmniAuth 企业微信插件。插件配置已包含在 docker-compose.yml 中。

#### 2.2 编辑环境变量

编辑 `gitlab/.env` 文件:

```bash
cd gitlab
vim .env
```

添加或修改以下配置:

```bash
# 微信扫码登录
WECHAT_OAUTH_ENABLED=true
WECHAT_APP_ID=ww1234567890abcdef
WECHAT_APP_SECRET=your-app-secret-here
WECHAT_OAUTH_NAME=微信扫码登录
```

**配置说明:**
- `WECHAT_OAUTH_ENABLED`: 启用微信 OAuth (`true` 或 `false`)
- `WECHAT_APP_ID`: 企业微信的 CorpID
- `WECHAT_APP_SECRET`: 应用的 Secret
- `WECHAT_OAUTH_NAME`: 登录按钮显示的文字

#### 2.3 获取企业 CorpID

1. 登录企业微信管理后台
2. 进入 **我的企业** → **企业信息**
3. 复制 **企业ID (CorpID)**

这个 CorpID 用于 `WECHAT_APP_ID` 配置。

#### 2.4 重启 GitLab

```bash
# 方法 1: 使用 Makefile
make restart

# 方法 2: 使用 Docker Compose
docker-compose restart gitlab

# 方法 3: 仅重新配置
docker exec gitlab gitlab-ctl reconfigure
```

#### 2.5 验证配置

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
- **微信扫码登录** 按钮

#### 3.2 使用微信扫码登录

1. 点击 **微信扫码登录** 按钮
2. 显示二维码
3. 使用企业微信扫描二维码
4. 在手机上确认授权
5. 自动跳转回 GitLab 并完成登录

#### 3.3 首次登录

首次使用微信登录时:
- GitLab 会自动创建新用户账户
- 用户名来自企业微信账号
- 邮箱来自企业微信账号(如果已配置)
- 可以在 GitLab 设置中修改个人信息

## 🔐 安全配置

### 1. 限制自动创建用户

如果不希望任何企业微信用户都能登录,可以配置手动审核:

编辑 `docker-compose.yml`:

```yaml
gitlab_rails['omniauth_block_auto_created_users'] = true
```

启用后:
- 用户首次登录后需要管理员手动激活
- 管理员在 **Admin Area** → **Users** 中审核新用户

### 2. 限制可见范围

在企业微信后台:
1. 进入应用详情
2. 修改 **可见范围**
3. 只添加允许访问 GitLab 的部门或成员

### 3. IP 白名单

在企业微信后台配置 IP 白名单:
1. 进入 **应用详情** → **开发者接口**
2. 设置 **企业可信IP**
3. 添加 GitLab 服务器的公网 IP

## 🔧 高级配置

### 1. 配置用户属性同步

编辑 `docker-compose.yml`,在 wechat_work 配置中添加:

```yaml
{
  name: 'wechat_work',
  label: '${WECHAT_OAUTH_NAME}',
  app_id: '${WECHAT_APP_ID}',
  app_secret: '${WECHAT_APP_SECRET}',
  args: {
    scope: 'snsapi_userinfo',
    sync_profile_from_provider: true,
    sync_profile_attributes: ['email', 'name', 'username'],
    sync_email_from_provider: true
  }
}
```

### 2. 自定义登录按钮

修改 `.env` 文件:

```bash
WECHAT_OAUTH_NAME=使用企业微信登录
```

### 3. 配置多个应用

如果有多个企业微信应用,可以配置多个 OAuth 提供商。

在 `docker-compose.yml` 中添加多个配置:

```yaml
gitlab_rails['omniauth_providers'] = [
  {
    name: 'wechat_work_1',
    label: '部门A微信登录',
    app_id: 'corpid1',
    app_secret: 'secret1'
  },
  {
    name: 'wechat_work_2',
    label: '部门B微信登录',
    app_id: 'corpid2',
    app_secret: 'secret2'
  }
]
```

### 4. 配置手机号映射

如果企业微信账号没有邮箱,可以使用手机号:

编辑 `docker-compose.yml`:

```yaml
args: {
  scope: 'snsapi_userinfo',
  use_mobile_as_email: true  # 使用手机号@公司域名 作为邮箱
}
```

## 🔍 故障排查

### 问题 1: 登录页面没有微信登录按钮

**可能原因:**
1. `WECHAT_OAUTH_ENABLED` 未设置为 `true`
2. GitLab 未重启或重新配置

**解决方案:**

```bash
# 检查环境变量
cat gitlab/.env | grep WECHAT

# 重启 GitLab
docker-compose restart gitlab

# 清除浏览器缓存
```

### 问题 2: 二维码无法显示

**可能原因:**
- 网页授权域名配置错误
- 浏览器阻止了跨域请求

**解决方案:**

1. 检查企业微信后台的可信域名配置
2. 确保域名完全匹配(不包含 https:// 和路径)
3. 检查浏览器控制台的错误信息

### 问题 3: 扫码后授权失败

**错误信息:**
```
Could not authenticate you from WechatWork
```

**可能原因:**
1. CorpID 或 Secret 错误
2. 回调地址配置错误
3. 应用权限不足

**解决方案:**

1. **验证凭证**:
```bash
# 检查 .env 文件
cat gitlab/.env | grep WECHAT_APP_ID
cat gitlab/.env | grep WECHAT_APP_SECRET
```

2. **检查回调地址**:
   - 企业微信后台配置的回调域名: `code.sky-flux.cn`
   - GitLab 实际使用的回调 URL: `https://code.sky-flux.cn/users/auth/wechat_work/callback`

3. **查看详细日志**:
```bash
docker logs gitlab | grep -i wechat
docker exec gitlab tail -f /var/log/gitlab/gitlab-rails/production.log | grep -i oauth
```

### 问题 4: 用户信息不完整

**现象:**
用户登录成功,但缺少邮箱或姓名

**原因:**
企业微信账号未配置完整信息

**解决方案:**

1. **配置企业微信通讯录**:
   - 进入 **通讯录** → 选择用户
   - 补充邮箱、姓名等信息

2. **使用手机号作为邮箱** (临时方案):

编辑 `docker-compose.yml`:
```yaml
args: {
  scope: 'snsapi_userinfo',
  use_mobile_as_email: true
}
```

### 问题 5: 提示 "redirect_uri 参数错误"

**原因:**
回调地址与企业微信配置不匹配

**解决方案:**

1. 检查企业微信后台配置:
   - **网页授权及JS-SDK** → **可信域名**: `code.sky-flux.cn`
   - **OAuth2.0网页授权** → **授权回调域**: `code.sky-flux.cn`

2. 确保两处配置完全一致,不包含 `https://` 或路径

### 问题 6: IP 不在白名单

**错误信息:**
```
IP not in whitelist
```

**解决方案:**

1. 登录企业微信管理后台
2. 进入应用详情 → **开发者接口**
3. 在 **企业可信IP** 中添加 GitLab 服务器的公网 IP

## 📊 用户管理

### 查看 OAuth 用户

1. 登录 GitLab 管理后台: `https://code.sky-flux.cn/admin`
2. 进入 **Users**
3. 查看用户列表中的 **Sign-in** 列,显示 `WechatWork` 的为微信登录用户

### 批量导入用户

如果希望批量创建用户:

```bash
# 进入 Rails Console
docker exec -it gitlab gitlab-rails console

# 从企业微信同步用户 (需要额外开发)
# 或使用 GitLab API 批量创建用户
```

## 📝 完整配置示例

### .env 文件

```bash
# 微信扫码登录
WECHAT_OAUTH_ENABLED=true
WECHAT_APP_ID=ww1234567890abcdef
WECHAT_APP_SECRET=1a2b3c4d5e6f7g8h9i0j1k2l3m4n5o6p
WECHAT_OAUTH_NAME=微信扫码登录
```

### docker-compose.yml 配置

```yaml
gitlab_rails['omniauth_enabled'] = true
gitlab_rails['omniauth_allow_single_sign_on'] = ['wechat_work']
gitlab_rails['omniauth_block_auto_created_users'] = false
gitlab_rails['omniauth_auto_link_user'] = ['wechat_work']
gitlab_rails['omniauth_providers'] = [
  {
    name: 'wechat_work',
    label: '微信扫码登录',
    app_id: 'ww1234567890abcdef',
    app_secret: 'secret',
    args: {
      scope: 'snsapi_userinfo'
    }
  }
]
```

## 🆚 企业微信 vs 个人微信

**注意**: 本配置指南仅适用于 **企业微信**,不支持个人微信扫码登录。

| 功能 | 企业微信 | 个人微信 |
|------|---------|---------|
| OAuth 登录 | ✅ 支持 | ❌ 不支持 |
| 扫码登录 | ✅ 支持 | ❌ 仅支持微信开放平台应用 |
| 用户管理 | ✅ 企业统一管理 | ❌ 个人账号 |
| 适用场景 | 企业内部应用 | 公开应用 |

如果需要支持个人微信登录,需要:
1. 注册微信开放平台账号
2. 创建网站应用
3. 使用不同的 OAuth 配置

## 🔗 相关链接

- [企业微信官网](https://work.weixin.qq.com/)
- [企业微信开发文档](https://developer.work.weixin.qq.com/)
- [企业微信 OAuth2.0 文档](https://developer.work.weixin.qq.com/document/path/91335)
- [GitLab OmniAuth 文档](https://docs.gitlab.com/ee/integration/omniauth.html)

## 🆘 获取帮助

遇到问题时:

1. 查看 GitLab 日志: `docker logs -f gitlab`
2. 查看企业微信管理后台的应用日志
3. 参考企业微信开发者文档
4. 联系企业微信技术支持

---

配置完成后,团队成员可以使用企业微信扫码快速登录 GitLab! 🎉
