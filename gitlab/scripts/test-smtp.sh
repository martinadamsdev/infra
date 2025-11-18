#!/bin/bash
# GitLab SMTP 邮件测试脚本
# 使用方法: ./test-smtp.sh <test-email-address>

set -e

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

if [ -z "$1" ]; then
    echo -e "${RED}错误: 请提供测试邮箱地址${NC}"
    echo ""
    echo "使用方法: $0 <test-email-address>"
    echo "示例: $0 test@example.com"
    exit 1
fi

TEST_EMAIL=$1

echo "========================================="
echo "GitLab SMTP 邮件测试"
echo "测试邮箱: $TEST_EMAIL"
echo "========================================="

# 检查 GitLab 容器是否运行
if ! docker ps | grep -q "gitlab"; then
    echo -e "${RED}错误: GitLab 容器未运行${NC}"
    exit 1
fi

echo -e "\n${YELLOW}1. 检查 SMTP 配置...${NC}"
docker exec gitlab grep -E "smtp_enable|smtp_address|smtp_port" /var/opt/gitlab/gitlab-rails/etc/gitlab.yml || true

echo -e "\n${YELLOW}2. 测试 SMTP 服务器连通性...${NC}"
if [ -f "../.env" ]; then
    source ../.env
    echo "SMTP 服务器: ${SMTP_ADDRESS}:${SMTP_PORT}"

    # 测试端口连通性
    if docker exec gitlab nc -zv ${SMTP_ADDRESS} ${SMTP_PORT} 2>&1; then
        echo -e "${GREEN}✓ SMTP 服务器可访问${NC}"
    else
        echo -e "${RED}✗ SMTP 服务器不可访问${NC}"
        echo "请检查网络连接和防火墙设置"
    fi
fi

echo -e "\n${YELLOW}3. 发送测试邮件...${NC}"
echo "收件人: $TEST_EMAIL"

# 创建临时 Ruby 脚本
cat > /tmp/test-email.rb <<EOF
email = Notify.test_email('${TEST_EMAIL}', 'GitLab SMTP 测试', 'This is a test email from GitLab SMTP configuration.')
begin
  email.deliver_now
  puts "邮件发送成功!"
  puts "请检查收件箱: ${TEST_EMAIL}"
rescue => e
  puts "邮件发送失败!"
  puts "错误: #{e.message}"
  puts "详细信息: #{e.backtrace.first(5).join("\n")}"
  exit 1
end
EOF

# 复制脚本到容器并执行
docker cp /tmp/test-email.rb gitlab:/tmp/
if docker exec gitlab gitlab-rails runner /tmp/test-email.rb; then
    echo -e "${GREEN}=========================================${NC}"
    echo -e "${GREEN}测试邮件已发送!${NC}"
    echo -e "${GREEN}=========================================${NC}"
    echo ""
    echo "请检查以下位置:"
    echo "  1. 收件箱: $TEST_EMAIL"
    echo "  2. 垃圾邮件文件夹"
    echo "  3. 如果未收到,请检查 GitLab 日志:"
    echo "     docker logs gitlab | grep -i smtp"
else
    echo -e "${RED}=========================================${NC}"
    echo -e "${RED}测试邮件发送失败${NC}"
    echo -e "${RED}=========================================${NC}"
    echo ""
    echo "故障排查步骤:"
    echo "  1. 检查 .env 文件中的 SMTP 配置"
    echo "  2. 验证 SMTP 用户名和密码"
    echo "  3. 查看详细日志:"
    echo "     docker exec gitlab tail -f /var/log/gitlab/gitlab-rails/production.log"
    echo "  4. 参考文档: docs/FEISHU-SMTP.md"
fi

# 清理临时文件
rm -f /tmp/test-email.rb
docker exec gitlab rm -f /tmp/test-email.rb 2>/dev/null || true

echo ""
echo "========================================="
echo "测试完成"
echo "========================================="
