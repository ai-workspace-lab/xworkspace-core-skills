---
name: xworkmate-workspace-delivery
description: >-
  XWorkmate Workspace（xworkmate-bridge + QMD + PostgreSQL/pgvector + 对象存储）与 AI-Memory-Hub（QMD + PG + 扩展存储）
  三级任务聚合与记忆系统的交付规范。涵盖 L1/L2/L3 分层、四层职责拆分（IaC / GitOps / Playbook Role / 极简 Shell 安装器）、
  dev / intranet / https / Vault 托管四种部署模式、"不落盘、不进日志、终端只打印一次"安全红线、标准部署成功卡片、
  镜像本地回退与 pull_policy、容器健康检查与端口冲突陷阱、规范文档与跨仓库 PR 流程。
  涉及 setup-xworkmate-workspace.sh、setup-ai-memory-hub.sh / setup-qmd-storage.sh、Doco-CD agent-context /
  xworkmate-workspace 编排、ai_memory_hub / xworkmate_workspace Ansible Role，或 QMD+PG 记忆系统交付时使用。
---

# XWorkmate Workspace 与 AI-Memory-Hub 交付规范

## 1. 目标拓扑（三级记忆）

```text
XWorkmate App（桌面/移动客户端，只读侧栏聚合 / 审批）
      │ ACP / HTTP :8787
      ▼
xworkmate-bridge（薄控制面：Agent Catalog、会话映射、鉴权、多执行器路由）
      │ HTTP Ingest & MCP :8181
      ▼
L1  QMD Server (QMD_BACKEND=pg)   —— 热检索，可丢弃、可从 L2 全量重建
      │ SQL :5432（宿主映射 :15432）
      ▼
L2  PostgreSQL 17 + pgvector + pg_jieba + pg_trgm + pgmq —— 唯一事实源 (SSOT)
      │ 冷归档 / 快照
      ▼
L3  云盘 / S3 / WebDAV —— GGUF 缓存、≥30 天历史、≥10 MB 附件，不可变 + sha256
```

硬性约束：
- L1 不允许持有独占数据；L2 才是权威层。
- App 第一期只读：不回写 L2，不改通用 UI 组件树，Bridge 来源任务必须带 `[Bridge/QMD]` 标签。
- Bridge 标准 API：`GET /api/v1/agent/catalog`、`POST /api/v1/agent/ingest`、`GET /api/v1/agent/threads`。

## 2. 四层职责拆分（必须遵守）

| 层 | 仓库角色 | 负责 | 禁止 |
| :--- | :--- | :--- | :--- |
| IaC | `iac_modules` | VPS/云主机、数据盘挂载 `/var/lib/xworkmate`、安全组（公网只开 80/443）、DNS A 记录 | 写应用配置 |
| GitOps | `gitops` | `compose/ai-memory-hub/`、`compose/xworkmate-workspace/` 的 `docker-compose.yml` + `Caddyfile.template`；`.doco-cd.<stack>.yml`；镜像版本轴；资源配额 | 任何 Token、密码、`.env` 明文凭据 |
| Playbook Role | `playbooks` | `roles/ai_memory_hub`、`roles/xworkmate_workspace`：目录与权限、Vault/KMS 取值、拉取 GitOps 声明、`docker_compose_v2` 启动、健康验证 | 不带 `no_log: true` 就处理机密 |
| Shell 安装器 | `platform-ops-toolkit/scripts` | 参数解析、依赖检查、调度 GitOps 声明 / `ansible-pull`、打印一次性卡片、`unset` | 用 heredoc 内联拼大段 Compose（目标：< 100 行） |

Role 目录骨架：

```text
roles/xworkmate_workspace/
├── defaults/main.yml   # 端口、镜像、data_dir、listen_ip
├── tasks/main.yml      # include: prereqs → secrets → compose → verify
├── tasks/prereqs.yml   # Docker 检查，mkdir 0700
├── tasks/secrets.yml   # hashi_vault lookup → 环境变量 → 内存生成；no_log: true
├── tasks/compose.yml   # get_url 拉 GitOps compose；docker_compose_v2 + env_data；no_log: true
├── tasks/verify.yml    # uri 探测 /api/v1/agent/catalog，until/retries
└── meta/main.yml
```

Compose 规范：变量统一写 `${VAR:-default}`，机密写 `${VAR:?VAR is required}`；`pull_policy: ${PULL_POLICY_X:-if_not_present}`；https 模式下 PG/QMD 只 `expose`，不映射 `ports`。

## 3. 安装器入口与参数

```bash
# 默认：All-in-One，绑定 127.0.0.1
curl -fsSL https://raw.githubusercontent.com/<org>/<toolkit-repo>/main/scripts/setup-xworkmate-workspace.sh | bash
curl -fsSL https://raw.githubusercontent.com/<org>/<toolkit-repo>/main/scripts/setup-ai-memory-hub.sh | bash   # 别名 setup-qmd-storage.sh

# 高级参数
bash -s -- --mode intranet                    # 绑定 0.0.0.0 / 局域网 IP
bash -s -- --domain bridge.example.com        # 自动切 https，由 Caddy 签 TLS，公网只开 80/443
bash -s -- --standalone --qmd-url <url>       # 仅 Bridge，连接外部已有的 AI-Memory-Hub
bash -s -- --pg-only                          # Memory-Hub：只部署 PG 底座
```

| 模式 | 暴露面 | 凭据来源 |
| :--- | :--- | :--- |
| dev / all-in-one | 127.0.0.1:8787 / 8181 / 15432 | 内存生成 |
| intranet | 内网网卡 / 0.0.0.0，靠 Token 鉴权 | 内存生成或环境变量 |
| https | 80/443（Caddy），DB 只走内部网络 | 内存生成或环境变量 |
| 托管 / 共享 / 团队节点 | 同 https | 由 Vault / KMS 先 `export`，执行完立即 `unset` |

凭据变量：`AI_WORKSPACE_AUTH_TOKEN`、`POSTGRES_PASSWORD`、`QMD_INGEST_TOKEN`、`QMD_MCP_TOKEN`。

`-h/--help` 必须 `exit 0`；未知参数 `exit 1`。

## 4. 安全红线

1. **不落盘**：不生成 `.env`；Compose 文件中不写机密；机密只通过父进程环境变量传给 `docker compose`。
2. **不进日志**：脚本第二行 `set +x`（`bash -x` 调用也要压住）；探针 `curl -s ... >/dev/null`；Ansible 涉及机密的任务全部 `no_log: true`。
3. **终端只打印一次**：健康检查通过后打印一次卡片，`trap cleanup_secrets EXIT` 负责 `unset`。
4. 目录权限：`BASE_DIR` 设为 `chmod 700`。

## 5. 标准部署成功卡片（格式固定）

```text
==========================================================================
              XWorkmate Agent Context Stack 部署成功！
==========================================================================
 部署模式       : <mode>
 服务地址 (URL) : <url>
 认证令牌 (Token): <token>
 [安全提示] Token 纯内存生成，未落地写入任何磁盘文件，也未记录到系统日志！
            请立即将上述 Token 复制并妥善保管（如存入 1Password / Vault）。
📱 【XWorkmate App 客户端连接配置】
   1. 打开 XWorkmate App -> 菜单点击「设置 (Settings)」
   2. 进入「账户与同步 (Account & Sync)」页面
   3. 在「ACP Bridge Server / 自建 Bridge 服务」中填写：
      • 服务器地址 (URL)  : <url>
      • 访问令牌 (Token)   : <token>
   4. 保存连接，侧栏任务列表将自动拉取并聚合 QMD 任务！
🔍 【快速连通性验证】
   curl -s -H "Authorization: Bearer <token>" <url>/api/v1/agent/catalog | jq .
==========================================================================
```

AI-Memory-Hub 卡片结构相同，URL 指向 QMD（`/mcp`），Token 显示 `QMD_INGEST_TOKEN`。

## 6. 已踩过的坑（必须规避）

| 现象 | 根因 | 规范做法 |
| :--- | :--- | :--- |
| `ghcr.io/<org>/qmd:<tag>: not found` | GHCR 镜像未公开推送，Compose 默认会去远端解析 | 先查本地镜像（`<tag>` → `qmd:latest` → `qmd:dev`），命中就设 `PULL_POLICY_*=never`；没有就从本地源码 `docker build`；正式发布前必须先把镜像推到 GHCR 并设为 public |
| `TLS handshake timeout` 拉取 ghcr | 网络问题 | 同上，优先走本地镜像；不要在安装器里无限重试 |
| QMD 一直 `unhealthy` | 镜像里没有 `curl`，而且 `/api/v1/agent/ingest/health` 不一定存在 | healthcheck 改成 `["CMD","node","-e","require('http').get('http://127.0.0.1:8181/mcp',r=>process.exit(r.statusCode<500?0:1))"]` |
| Bridge 健康检查失败 | `debian:bookworm-slim` 运行时镜像没有 `curl` | Dockerfile 里 `apt-get install ca-certificates curl` |
| `Bind for 127.0.0.1:15432 failed: port is already allocated` | 宿主机已有 `existing-postgresql` 占用 15432；判断"占用者是否是我们自己的容器"只看了容器名 | 端口被占时，用 `docker port <container> 5432` 比对实际发布的端口，只有占用者确实是本栈容器才复用，否则自动顺延（PG +1，Bridge/QMD +10000），并在卡片里显示实际端口 |
| QMD 镜像 `linux/amd64` 与 arm64 主机不匹配的警告 | 镜像是用 `--platform linux/amd64` 构建的 | 发布 multi-arch 镜像（`docker buildx --platform linux/amd64,linux/arm64`） |
| `Cannot find package 'sqlite-vec-linux-x64'` | pg 后端用不到 sqlite-vec，只是告警 | 可忽略；不要在容器里跑全量 `npm install`（`node-llama-cpp` 会下载几百 MB） |
| `docker compose down` 静默失败 | Compose 中用了 `${VAR:?}`，down 时没有传入机密变量 | 清理时用 `docker rm -f workspace-postgresql workspace-qmd workspace-bridge`，或给 down 也传入占位环境变量 |

## 7. 文档与配图约束

- 规范文档与架构白皮书应保存在架构/知识仓库的三级记忆规范目录中，总索引统一登记条目号与版本。
- 配图资产建议集中于规范同级的 `assets/` 目录（如分层架构图、`App Dashboard` 与 `Bridge Connect` 交互示意图）。
- 文档中引用图片一律使用相对路径，严禁写入本机 `file://` 绝对路径。

## 8. 跨仓库 PR 流程

1. 涉及的仓库角色：`platform-ops-toolkit`（安装器）、`gitops`（compose / doco-cd）、`playbooks`（roles）、`bridge` / `qmd`（镜像与 Dockerfile）、`docs/knowledge`（架构文档）。
2. 每个仓库都要从**最新的 `origin/main`** 切特性分支（建议用 `git worktree`）；不要在别人进行中的分支上提交。
3. 只 `git add` 本次改动的具体路径；工作树里已有的无关修改或未跟踪文件一律不要带进提交。
4. 合并顺序：bridge/qmd 镜像 → gitops → playbooks → toolkit 安装器 → docs/knowledge 文档。
5. 提交前检查：`bash -n`、`shellcheck`、`gitleaks`（确认没有机密）、`docker compose config`（传入占位变量）。
6. 使用标准 PR 评审后合并；分支保护或 CI 失败时不得强推，要报告阻塞点。

## 9. 验收清单

1. `SELECT extname FROM pg_extension WHERE extname IN ('vector','pg_trgm','pg_jieba');` 返回 3 行。
2. QMD `/mcp` 返回状态码 < 500，容器 `healthy`。
3. `curl -H "Authorization: Bearer <token>" <url>/api/v1/agent/catalog` 返回 HTTP 200。
4. App 中配置 Bridge 后，侧栏出现带 `[Bridge/QMD]` 标签的任务。
5. `grep -r <token> ~/.xworkmate-workspace /var/log` 没有命中，`ls ~/.xworkmate-workspace` 里没有 `.env`。
