# GitLab Docker Compose Makefile
# 简化常用操作

.PHONY: help init start stop restart logs status backup restore clean update

# 默认目标
.DEFAULT_GOAL := help

# 颜色定义
GREEN  := \033[0;32m
YELLOW := \033[0;33m
RED    := \033[0;31m
NC     := \033[0m # No Color

help: ## 显示帮助信息
	@echo "${GREEN}GitLab Docker Compose 命令${NC}"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  ${YELLOW}%-15s${NC} %s\n", $$1, $$2}'
	@echo ""

init: ## 初始化环境 (首次部署运行)
	@echo "${GREEN}初始化 GitLab 环境...${NC}"
	@cd scripts && ./init.sh

start: ## 启动所有服务
	@echo "${GREEN}启动 GitLab 服务...${NC}"
	@docker-compose up -d
	@echo "${GREEN}服务已启动!${NC}"
	@echo "查看日志: make logs"

stop: ## 停止所有服务
	@echo "${YELLOW}停止 GitLab 服务...${NC}"
	@docker-compose stop
	@echo "${GREEN}服务已停止${NC}"

restart: ## 重启所有服务
	@echo "${YELLOW}重启 GitLab 服务...${NC}"
	@docker-compose restart
	@echo "${GREEN}服务已重启${NC}"

down: ## 停止并删除容器 (数据保留)
	@echo "${RED}停止并删除容器...${NC}"
	@docker-compose down
	@echo "${GREEN}容器已删除${NC}"

logs: ## 查看所有服务日志
	@docker-compose logs -f

logs-gitlab: ## 查看 GitLab 日志
	@docker-compose logs -f gitlab

logs-traefik: ## 查看 Traefik 日志
	@docker-compose logs -f traefik

logs-runner: ## 查看 Runner 日志
	@docker-compose logs -f gitlab-runner

status: ## 查看服务状态
	@echo "${GREEN}容器状态:${NC}"
	@docker-compose ps
	@echo ""
	@echo "${GREEN}资源使用:${NC}"
	@docker stats --no-stream

health: ## 检查服务健康状态
	@echo "${GREEN}GitLab 健康检查:${NC}"
	@docker exec gitlab gitlab-ctl status || true
	@echo ""
	@echo "${GREEN}Traefik 健康检查:${NC}"
	@docker exec traefik traefik healthcheck --ping || true

backup: ## 备份 GitLab 数据
	@echo "${GREEN}开始备份...${NC}"
	@cd scripts && ./backup.sh
	@echo "${GREEN}备份完成${NC}"

restore: ## 恢复 GitLab 数据 (需要指定时间戳: make restore TIMESTAMP=20240101_120000)
	@if [ -z "$(TIMESTAMP)" ]; then \
		echo "${RED}错误: 请指定备份时间戳${NC}"; \
		echo "用法: make restore TIMESTAMP=20240101_120000"; \
		ls -lh backups/*.tar 2>/dev/null || true; \
	else \
		echo "${YELLOW}恢复备份 $(TIMESTAMP)...${NC}"; \
		cd scripts && ./restore.sh $(TIMESTAMP); \
		echo "${GREEN}恢复完成${NC}"; \
	fi

register-runner: ## 注册 GitLab Runner (需要指定令牌: make register-runner TOKEN=xxx)
	@if [ -z "$(TOKEN)" ]; then \
		echo "${RED}错误: 请指定注册令牌${NC}"; \
		echo "用法: make register-runner TOKEN=your-registration-token"; \
	else \
		echo "${GREEN}注册 Runner...${NC}"; \
		cd scripts && ./register-runner.sh $(TOKEN); \
	fi

update: ## 更新 GitLab 到最新版本
	@echo "${YELLOW}更新 GitLab...${NC}"
	@echo "${YELLOW}1. 备份数据...${NC}"
	@$(MAKE) backup
	@echo "${YELLOW}2. 拉取最新镜像...${NC}"
	@docker-compose pull
	@echo "${YELLOW}3. 重启服务...${NC}"
	@docker-compose up -d
	@echo "${GREEN}更新完成${NC}"

clean: ## 清理 Docker 资源 (镜像、容器、卷)
	@echo "${RED}清理 Docker 资源...${NC}"
	@docker system prune -f
	@echo "${GREEN}清理完成${NC}"

clean-logs: ## 清理日志文件
	@echo "${YELLOW}清理日志文件...${NC}"
	@docker exec gitlab gitlab-ctl registry-garbage-collect || true
	@echo "${GREEN}日志清理完成${NC}"

shell-gitlab: ## 进入 GitLab 容器 Shell
	@docker exec -it gitlab bash

shell-traefik: ## 进入 Traefik 容器 Shell
	@docker exec -it traefik sh

shell-runner: ## 进入 Runner 容器 Shell
	@docker exec -it gitlab-runner bash

console: ## 进入 GitLab Rails Console
	@echo "${YELLOW}进入 GitLab Rails Console...${NC}"
	@docker exec -it gitlab gitlab-rails console

env: ## 检查环境变量配置
	@if [ -f .env ]; then \
		echo "${GREEN}当前配置:${NC}"; \
		cat .env | grep -v "^#" | grep -v "^$$" | grep -v "PASSWORD" | grep -v "TOKEN"; \
	else \
		echo "${RED}错误: .env 文件不存在${NC}"; \
		echo "请先运行: cp .env.example .env"; \
	fi

test-smtp: ## 测试 SMTP 邮件配置 (需要指定邮箱: make test-smtp EMAIL=test@example.com)
	@if [ -z "$(EMAIL)" ]; then \
		echo "${RED}错误: 请指定测试邮箱地址${NC}"; \
		echo "用法: make test-smtp EMAIL=test@example.com"; \
	else \
		echo "${GREEN}测试 SMTP 配置...${NC}"; \
		cd scripts && ./test-smtp.sh $(EMAIL); \
	fi

rebuild: ## 重建并重启所有服务
	@echo "${YELLOW}重建服务...${NC}"
	@docker-compose down
	@docker-compose up -d --build
	@echo "${GREEN}重建完成${NC}"

pull: ## 拉取最新镜像
	@docker-compose pull

ps: ## 查看容器列表
	@docker-compose ps

top: ## 查看容器进程
	@docker-compose top
