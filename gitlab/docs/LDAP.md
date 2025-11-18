# GitLab LDAP 集成配置指南

本文档说明如何配置 GitLab 的 LDAP 集成,实现企业统一身份认证。支持飞书 LDAP、Active Directory、OpenLDAP 等标准 LDAP 服务。

## 📋 前提条件

- 拥有 LDAP 服务器访问权限
- 了解 LDAP 服务器的 DN 结构
- GitLab 已部署并可访问

## 🔧 支持的 LDAP 服务

- **飞书 LDAP** - 飞书企业通讯录
- **Active Directory** - Windows 域控制器
- **OpenLDAP** - 开源 LDAP 服务
- **其他兼容 LDAP 的服务**

## 配置步骤

### 1. 飞书 LDAP 配置

#### 1.1 在飞书管理后台启用 LDAP

1. 登录飞书管理后台: [https://feishu.cn/admin](https://feishu.cn/admin)
2. 进入 **安全与合规** → **数据与API访问** → **LDAP服务**
3. 启用 LDAP 服务
4. 获取以下信息:
   - **LDAP 服务器地址**: `ldap.feishu.cn`
   - **端口**: `636` (SSL/TLS)
   - **Base DN**: `ou=users,dc=你的企业ID,dc=feishu,dc=cn`
   - **绑定DN和密码**: 创建 LDAP 管理员账户

#### 1.2 创建 LDAP 管理员账户

1. 在飞书 LDAP 设置页面创建管理员账户
2. 记录管理员 DN 和密码

**示例:**
```
Bind DN: cn=admin,ou=service,dc=123456,dc=feishu,dc=cn
Password: your-ldap-password
```

#### 1.3 配置 GitLab

编辑 `gitlab/.env` 文件:

```bash
# LDAP 配置 (飞书企业 LDAP)
LDAP_ENABLED=true
LDAP_HOST=ldap.feishu.cn
LDAP_PORT=636
LDAP_METHOD=ssl

# 使用在飞书创建的管理员账户
LDAP_BIND_DN=cn=admin,ou=service,dc=123456,dc=feishu,dc=cn
LDAP_PASSWORD=your-ldap-password

# Base DN (替换为你的企业ID)
LDAP_BASE=ou=users,dc=123456,dc=feishu,dc=cn

# 用户过滤器
LDAP_USER_FILTER=(objectClass=inetOrgPerson)

# 属性映射
LDAP_UID=uid
LDAP_NAME_ATTRIBUTE=cn
LDAP_EMAIL_ATTRIBUTE=mail
```

### 2. Active Directory 配置

#### 2.1 准备 AD 信息

收集以下 Active Directory 信息:

- **域控制器地址**: 如 `ad.example.com`
- **端口**: `389` (LDAP) 或 `636` (LDAPS)
- **Base DN**: 如 `DC=example,DC=com`
- **服务账户**: 具有读取权限的 AD 账户

#### 2.2 配置 GitLab

编辑 `gitlab/.env` 文件:

```bash
# Active Directory 配置
LDAP_ENABLED=true
LDAP_HOST=ad.example.com
LDAP_PORT=389
LDAP_METHOD=plain  # 或 ssl, tls

# AD 服务账户
LDAP_BIND_DN=CN=GitLab Service,OU=Service Accounts,DC=example,DC=com
LDAP_PASSWORD=ad-service-password

# Base DN
LDAP_BASE=OU=Users,DC=example,DC=com

# AD 用户过滤器
LDAP_USER_FILTER=(&(objectClass=user)(sAMAccountName=%{username}))

# 属性映射
LDAP_UID=sAMAccountName
LDAP_NAME_ATTRIBUTE=cn
LDAP_EMAIL_ATTRIBUTE=mail
```

#### 2.3 Active Directory 高级配置

如果使用 AD,需要修改 `docker-compose.yml`:

```yaml
gitlab_rails['ldap_servers'] = YAML.load <<-EOS
  main:
    label: 'Active Directory'
    host: '${LDAP_HOST}'
    port: ${LDAP_PORT}
    uid: 'sAMAccountName'
    bind_dn: '${LDAP_BIND_DN}'
    password: '${LDAP_PASSWORD}'
    encryption: '${LDAP_METHOD}'
    verify_certificates: true
    active_directory: true  # 启用 AD 模式
    allow_username_or_email_login: true
    block_auto_created_users: false
    base: '${LDAP_BASE}'
    user_filter: ''
    attributes:
      username: ['sAMAccountName', 'userPrincipalName']
      email: ['mail', 'email', 'userPrincipalName']
      name: 'cn'
      first_name: 'givenName'
      last_name: 'sn'
EOS
```

### 3. OpenLDAP 配置

#### 3.1 准备 OpenLDAP 信息

- **服务器地址**: 如 `ldap.example.com`
- **端口**: `389` (LDAP) 或 `636` (LDAPS)
- **Base DN**: 如 `dc=example,dc=com`
- **管理员DN**: 如 `cn=admin,dc=example,dc=com`

#### 3.2 配置 GitLab

编辑 `gitlab/.env` 文件:

```bash
# OpenLDAP 配置
LDAP_ENABLED=true
LDAP_HOST=ldap.example.com
LDAP_PORT=636
LDAP_METHOD=ssl

# 管理员账户
LDAP_BIND_DN=cn=admin,dc=example,dc=com
LDAP_PASSWORD=ldap-admin-password

# Base DN
LDAP_BASE=ou=people,dc=example,dc=com

# 用户过滤器
LDAP_USER_FILTER=(objectClass=inetOrgPerson)

# 属性映射
LDAP_UID=uid
LDAP_NAME_ATTRIBUTE=cn
LDAP_EMAIL_ATTRIBUTE=mail
```

### 4. 应用配置

#### 4.1 重启 GitLab

```bash
# 方法 1: 使用 Makefile
make restart

# 方法 2: 使用 Docker Compose
docker-compose restart gitlab

# 方法 3: 仅重新配置
docker exec gitlab gitlab-ctl reconfigure
```

#### 4.2 验证配置

```bash
# 检查 LDAP 配置
docker exec gitlab gitlab-rake gitlab:ldap:check

# 查看详细日志
docker logs gitlab | grep -i ldap
```

### 5. 测试 LDAP 登录

#### 5.1 使用 LDAP 账户登录

1. 访问 GitLab 登录页面: `https://code.sky-flux.cn/users/sign_in`
2. 使用 LDAP 用户名和密码登录
3. 首次登录会自动创建 GitLab 账户

#### 5.2 验证用户信息

登录后检查:
- 用户名是否正确
- 邮箱是否正确
- 姓名是否正确

## 🔐 安全配置

### 1. 使用 SSL/TLS 加密

**推荐使用加密连接:**

```bash
LDAP_PORT=636
LDAP_METHOD=ssl
```

或使用 STARTTLS:

```bash
LDAP_PORT=389
LDAP_METHOD=tls
```

### 2. 限制 LDAP 服务账户权限

LDAP 服务账户应该:
- 只有读取权限
- 仅能访问用户 OU
- 定期更换密码

### 3. 配置用户过滤器

使用用户过滤器限制可以登录的用户:

```bash
# 只允许特定组的用户
LDAP_USER_FILTER=(&(objectClass=inetOrgPerson)(memberOf=cn=gitlab-users,ou=groups,dc=example,dc=com))

# 只允许特定部门的用户
LDAP_USER_FILTER=(&(objectClass=inetOrgPerson)(ou=IT))
```

### 4. 启用用户审核

如果不希望自动创建用户:

编辑 `docker-compose.yml`:

```yaml
block_auto_created_users: true
```

启用后,LDAP 用户首次登录需要管理员手动激活。

## 🔧 高级配置

### 1. 配置多个 LDAP 服务器

GitLab 支持配置多个 LDAP 服务器:

编辑 `docker-compose.yml`:

```yaml
gitlab_rails['ldap_servers'] = YAML.load <<-EOS
  main:
    label: '主LDAP服务器'
    host: 'ldap1.example.com'
    port: 636
    uid: 'uid'
    bind_dn: 'cn=admin,dc=example,dc=com'
    password: 'password1'
    encryption: 'ssl'
    base: 'ou=users,dc=example,dc=com'

  secondary:
    label: '备用LDAP服务器'
    host: 'ldap2.example.com'
    port: 636
    uid: 'uid'
    bind_dn: 'cn=admin,dc=example,dc=com'
    password: 'password2'
    encryption: 'ssl'
    base: 'ou=users,dc=example,dc=com'
EOS
```

### 2. 配置 LDAP 组同步

同步 LDAP 组到 GitLab 组:

```yaml
gitlab_rails['ldap_servers'] = YAML.load <<-EOS
  main:
    # ... 其他配置 ...
    group_base: 'ou=groups,dc=example,dc=com'
    admin_group: 'cn=gitlab-admins,ou=groups,dc=example,dc=com'
    sync_ssh_keys: true
EOS
```

### 3. 自定义属性映射

映射更多 LDAP 属性:

```yaml
attributes:
  username: ['uid', 'sAMAccountName']
  email: ['mail', 'email', 'userPrincipalName']
  name: 'cn'
  first_name: 'givenName'
  last_name: 'sn'
  employee_number: 'employeeNumber'  # 员工编号
  department: 'departmentNumber'      # 部门
  title: 'title'                      # 职位
```

### 4. 配置 LDAP 缓存

提升性能:

```yaml
gitlab_rails['ldap_sync_worker_cron'] = "30 1 * * *"  # 每天凌晨1:30同步
gitlab_rails['ldap_sync_time'] = 3600                 # 缓存1小时
```

## 🔍 故障排查

### 问题 1: 无法连接 LDAP 服务器

**错误信息:**
```
Could not authenticate you from Ldap because "Connection refused"
```

**解决方案:**

1. **测试连接性**:
```bash
# 从 GitLab 容器测试连接
docker exec gitlab telnet ldap.feishu.cn 636

# 或使用 nc
docker exec gitlab nc -zv ldap.feishu.cn 636
```

2. **检查防火墙**:
   - 确保 GitLab 服务器可以访问 LDAP 端口(389/636)
   - 检查 LDAP 服务器的防火墙规则

3. **检查 DNS 解析**:
```bash
docker exec gitlab nslookup ldap.feishu.cn
```

### 问题 2: LDAP 绑定失败

**错误信息:**
```
LDAP bind failed: Invalid credentials
```

**解决方案:**

1. **验证绑定 DN 和密码**:
```bash
# 使用 ldapsearch 测试
docker exec gitlab ldapsearch -x \
  -H ldaps://ldap.feishu.cn:636 \
  -D "cn=admin,ou=service,dc=123456,dc=feishu,dc=cn" \
  -W \
  -b "ou=users,dc=123456,dc=feishu,dc=cn"
```

2. **检查 DN 格式**:
   - 确保 DN 格式正确
   - 注意大小写
   - 检查是否有多余的空格

### 问题 3: 找不到用户

**错误信息:**
```
Could not find user in LDAP
```

**解决方案:**

1. **检查 Base DN**:
```bash
# 搜索用户
docker exec gitlab ldapsearch -x \
  -H ldaps://ldap.feishu.cn:636 \
  -D "cn=admin,ou=service,dc=123456,dc=feishu,dc=cn" \
  -W \
  -b "ou=users,dc=123456,dc=feishu,dc=cn" \
  "(uid=username)"
```

2. **检查用户过滤器**:
   - 确保用户满足过滤器条件
   - 测试不同的过滤器

3. **检查 UID 属性**:
   - 确认 UID 属性名称正确
   - 飞书使用 `uid`
   - AD 使用 `sAMAccountName`

### 问题 4: 用户信息不完整

**现象:**
用户可以登录,但缺少邮箱或姓名

**解决方案:**

1. **检查 LDAP 属性**:
```bash
# 查看用户的所有属性
docker exec gitlab ldapsearch -x \
  -H ldaps://ldap.feishu.cn:636 \
  -D "cn=admin,ou=service,dc=123456,dc=feishu,dc=cn" \
  -W \
  -b "ou=users,dc=123456,dc=feishu,dc=cn" \
  "(uid=username)" \
  "*"
```

2. **调整属性映射**:
   - 根据实际 LDAP 属性调整配置
   - 使用多个候选属性

### 问题 5: SSL 证书验证失败

**错误信息:**
```
SSL certificate verify failed
```

**解决方案:**

**选项 1: 安装证书** (推荐)
```bash
# 复制证书到容器
docker cp ldap-ca.crt gitlab:/usr/local/share/ca-certificates/

# 更新证书
docker exec gitlab update-ca-certificates

# 重启 GitLab
docker-compose restart gitlab
```

**选项 2: 禁用证书验证** (不推荐)
```yaml
verify_certificates: false
```

## 📊 用户管理

### 查看 LDAP 用户

```bash
# 进入 Rails Console
docker exec -it gitlab gitlab-rails console

# 查询 LDAP 用户
User.where(provider: 'ldapmain').count

# 查看特定用户
user = User.find_by(username: 'username')
user.identities
```

### 同步 LDAP 用户

```bash
# 手动触发 LDAP 同步
docker exec gitlab gitlab-rake gitlab:ldap:check

# 同步所有用户
docker exec gitlab gitlab-rake gitlab:ldap:sync:all

# 同步特定组
docker exec gitlab gitlab-rake gitlab:ldap:sync:group GROUP_ID
```

### 删除 LDAP 关联

```bash
# 进入 Rails Console
docker exec -it gitlab gitlab-rails console

# 删除用户的 LDAP 身份
user = User.find_by(username: 'username')
identity = user.identities.find_by(provider: 'ldapmain')
identity.destroy
```

## 📝 完整配置示例

### 飞书 LDAP

```bash
# .env 文件
LDAP_ENABLED=true
LDAP_HOST=ldap.feishu.cn
LDAP_PORT=636
LDAP_METHOD=ssl
LDAP_BIND_DN=cn=admin,ou=service,dc=123456,dc=feishu,dc=cn
LDAP_PASSWORD=your-password
LDAP_BASE=ou=users,dc=123456,dc=feishu,dc=cn
LDAP_USER_FILTER=(objectClass=inetOrgPerson)
LDAP_UID=uid
LDAP_NAME_ATTRIBUTE=cn
LDAP_EMAIL_ATTRIBUTE=mail
```

### Active Directory

```bash
# .env 文件
LDAP_ENABLED=true
LDAP_HOST=ad.example.com
LDAP_PORT=389
LDAP_METHOD=plain
LDAP_BIND_DN=CN=GitLab Service,OU=Service Accounts,DC=example,DC=com
LDAP_PASSWORD=ad-password
LDAP_BASE=OU=Users,DC=example,DC=com
LDAP_USER_FILTER=(&(objectClass=user)(sAMAccountName=%{username}))
LDAP_UID=sAMAccountName
LDAP_NAME_ATTRIBUTE=cn
LDAP_EMAIL_ATTRIBUTE=mail
```

## 🔗 相关链接

- [GitLab LDAP 文档](https://docs.gitlab.com/ee/administration/auth/ldap/)
- [飞书 LDAP 文档](https://www.feishu.cn/hc/zh-CN/articles/360049068061)
- [Active Directory 文档](https://docs.microsoft.com/en-us/windows-server/identity/ad-ds/)
- [OpenLDAP 文档](https://www.openldap.org/doc/)

## 🆘 获取帮助

遇到问题时:

1. 查看 GitLab LDAP 检查: `docker exec gitlab gitlab-rake gitlab:ldap:check`
2. 查看详细日志: `docker logs gitlab | grep -i ldap`
3. 使用 ldapsearch 工具测试连接
4. 参考相关服务的官方文档

---

配置完成后,用户可以使用企业统一身份登录 GitLab! 🎉
