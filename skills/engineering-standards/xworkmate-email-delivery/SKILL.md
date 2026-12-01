---
name: xworkmate-email-delivery
description: >-
  事务邮件投递架构全链路指南与排障手册。涵盖凭据平面（Vault -> Secret Manager -> Cloud Run -> SMTP STARTTLS）
  与 DNS 授权平面（GitOps -> Toolkit -> Playbooks -> DNS SPF/DKIM/DMARC）、安全防护约束、上线前阻塞项排查
  及跨仓库变更依赖。当涉及事务邮件发送、SMTP 配置、DNS 邮箱记录（SPF/DKIM/DMARC）、邮件投递失败排查时激活。
---

# 事务邮件投递架构与运维指南

涵盖注册验证码、邮箱验证、密码找回等核心事务邮件的完整交付链路。

---

## 核心架构原则：两平面交汇

邮件投递由两个互相独立、但必须同时成立的平面组成：

```
       [ 凭据平面 · CREDENTIAL ]                   [ DNS 平面 · AUTHORISATION ]
                 │                                             │
      Vault (platform/smtp/google)                            GitOps (email-dns.yaml)
                 │                                             │
      Secret Manager (smtp-*)                                 Toolkit (configure-email-dns)
                 │                                             │
      Cloud Run (accounts-service)                            Playbooks (reconciler)
                 │ (STARTTLS :587)                             │
                 ▼                                             ▼
          smtp.gmail.com                                 DNS Provider (SPF/DKIM/DMARC)
                 │                                             │
                 └──────────────► [ 发件身份 ] ◄───────────────┘
                              no-reply@example.com
                              (以此身份发信 / 授权此身份)
```

> [!CAUTION]
> **DNS 必须先于凭据生效！**
> 两个平面没有共享运行时依赖，可以独立部署。如果凭据先行，邮件会在缺少 SPF/DKIM 背书的情况下直接送达对端，服务端日志看似完全正常，但收件方端会静默拒信或进垃圾箱。

---

## 一、凭据平面规范 (Credential Plane)

### 1. 源头与作用域
- **Vault 路径**: `kv/data/<env>/platform/smtp/google`
- **作用域原则**: 必须使用 `platform` 作用域，严禁使用单一业务服务作用域（如 `accounts`）。发信身份属于平台基础设施（多个业务服务共用此身份），按服务拆分会导致凭据多处存储与轮换脱节。
- **认证账号 vs 发件别名**:
  - `username`: `sender-account@example.com`（必须是真实用户，邮件组或分发列表无法进行 SMTP 认证）
  - `password`: 16 位应用专用密码（**必须去除全部空格**）
  - `SMTP_FROM`: `BrandName <no-reply@example.com>`（`no-reply` 为该真实用户的已验证别名；若配置了域名别名 `alias.example.com`，`no-reply@alias.example.com` 同样成立）

### 2. 同步脚手架 (`sync_smtp_secrets.sh`)
- **同步机制**: 从 Vault 读出同步至云端 Secret Manager。无服务器服务（如 Cloud Run）仅挂载 `secretKeyRef`，严禁退化为明文环境变量更新（防止口令暴露在服务描述与审计记录中）。
- **幂等与审计**: 值未发生变化时不创建新 Secret 版本，防止版本膨胀并保护轮换审计记录。
- **缺失容忍度**:
  - 路径不存在：打印 notice 并跳过，该环境静默禁用发信能力（非生产预览环境允许未配置）。
  - 路径存在但缺少 `username`/`password`：直接报错退出（属于配置错误，不可宽容）。

### 3. 容器注入与发送协议
- **TLS 模式强制**: 容器内运行时配置必须显式固定 `tls.mode = starttls`，**严禁使用 `auto`**。`auto` 在对端未广播 STARTTLS 时会静默降级为明文，而 Go `smtp.PlainAuth` 拒绝在明文信道发送凭据，抛出的错误极易被误判为"密码错误"。
- **发送超时**: 同步发送，10 秒硬超时。失败转换为 `500 verification_failed` 或 `504 smtp_timeout`。

---

## 二、DNS 平面规范 (DNS Plane)

### 1. 职责分层
| 层次 | 仓库角色 | 文件路径 | 职责 |
| :--- | :--- | :--- | :--- |
| **声明** | `gitops` | `resources/<zone>/<env>/dns/email-dns.yaml` | 期望状态：MX、SPF include、DKIM selector、DMARC。全部纳入 Git。 |
| **对账** | `playbooks` | `configure_email_dns.yml` | Ansible 对账器。按 `name/type` 联合比对，先删后增。 |
| **调度** | `platform-ops-toolkit` | `.github/workflows/configure-email-dns.yaml` | 唯一入口流水线。zone 串行、不 fail-fast。OIDC 换取 Vault 凭据。 |
| **凭据** | `Vault` | `kv/data/<env>/platform-email-dns` | DNS Provider API Token（最小权限：`Zone:Read` + `DNS:Edit`）。 |

### 2. 对账器三项绝对约束 (Reconciler Guardrails)
1. **不接管 apex TXT 记录**: 根域名 TXT 包含域名所有权验证 token（如搜索引擎站长验证、外部平台验证）。对账器禁止清空 apex TXT，若有未知声明命中根 TXT 必须直接失败。
2. **绝不发布第二条 `v=spf1`**: 多个 provider 的 SPF 必须合并至单条记录内发布。发布两条 `v=spf1` 会触发 RFC 违规，导致邮件接收方 100% 判定 SPF 失败。
3. **不发布未生成的 DKIM**: 若 `content` 为空（尚未在邮件管理控制台生成密钥），对账器必须跳过并打印引导提示，严禁向 DNS 写入空或残缺 selector。

---

## 三、上线前三大阻塞项预防清单 (Pre-Launch Checklist)

| 检查项 | 风险原因 | 预防与处理规范 |
| :--- | :--- | :--- |
| **应用专用密码空格校验** | 从管理后台复制的密码常带空格（19 字符）。Go `smtp.PlainAuth` 原样发送会导致认证必败。 | 入库前脚本自动清洗空格，确保仅保留 16 位有效字符再写入 Vault。 |
| **凭据暴露立即轮换** | 应用专用密码通常绕过 MFA，若在日志、终端输出或协作记录中暴露即等同长期主权限。 | 严禁明文打印；一旦怀疑暴露，立即在发信方控制台注销旧密码并生成新密码写入 Vault。 |
| **Vault 根令牌治理** | 长期有效的 `auth/token/root` 会放大横向渗透风险。 | 初始化与 unseal 验证通过后，遵循最小权限原则及时吊销临时 root token，日常自动化统一走 OIDC/AppRole。 |

---

## 四、跨仓库协同与 PR 合并依赖序

涉及对账脚本、CI 调度器与 GitOps 声明的联动变更时，必须严格遵守依赖拓扑：

```
[步骤 ① Reconciler role/playbook PR] ──► [步骤 ② CI dispatch workflow PR] ──► [步骤 ③ GitOps cleanup PR]
       (重命名或更新 playbook 契约)                 (上线或切换调度工作流)                 (清理废弃旧声明)
```

> [!WARNING]
> 顺序不可逆：若先合并 CI 调度 PR，流水线会因找不到对应名称的 playbook 文件而报错；若提前合入 GitOps 清理 PR，旧对账器将无法识别已变更的状态格式。
