# CLAUDE.md — 项目总览

> E:\projects 下所有项目的索引。每个子项目有自己的 CLAUDE.md（12条规则模板），本文件仅记录项目目录级别的上下文。
> 最后更新：2026-12-26

---

## 项目一览

| 目录 | 类型 | 简介 |
|------|------|------|
| acuven-openclaw-control-plane | Python 服务（标准库） | OpenClaw 控制面：Telegram 四条命令（开启/状态/取消/批准）→ 控制 API（独立主机，经 Tailscale）→ 本机 Windows Worker 在 MXC 沙箱里执行业务仓库的登记任务、开 Draft PR；推送运行通知、推荐下一个任务。改动需独立受限审查，合并后手动部署 |
| acuven-openclaw-control-plane-deploy | 部署副本 | 控制面的 detached checkout，Worker 计划任务从这里运行；只在部署时切换 commit，不在里面开发 |
| acuven-openclaw-control-plane-worktrees | worktree 目录 | 控制面各任务分支的 git worktree |
| acuven-project-template | 项目模板 | GitHub 私有模板仓库（新项目用「Use this template」起步）。新项目起点（只有核心）：`.platform/` 三个契约骨架、planning-v1 空计划块、满足 D1–D5 的 CI / 部署工作流骨架、CLAUDE.md / AGENTS.md 规则骨架；新项目会话照 `TEMPLATE-GUIDE.md` 生成出能交给 OpenClaw 接手的结构。前端 / 后端 / 电商等模块等第二个项目跑通后再沉淀 |
| acuven-shop | Web 全栈 | Acuven 品牌公开网店演示站（shop.acuventech.com）：潜在客户自己走完选购、下单、模拟支付、退款，全部是演示，不发生真实交易或履约；由模板起步的第一个项目（project_id `acuven_shop`）。FastAPI + SQLAlchemy/Alembic + 共享 MySQL/Redis 里的独立库，前端 Vite + React + TypeScript；公开 GitHub 仓库，合并到 main 即按提交 SHA 自动部署生产。编号任务 `SHOP-TASK-NNN` 登记在 `.platform/tasks.yaml`；控制面登记待办（2026-12-09 起 OpenClaw 暂停：ACVDEV-TASK-208 改为 `paused`、`worker: none`，Worker 计划任务已禁用，只剩项目 bot 里的大白话桌面任务） |
| acuven_hub | 文档 | 统一系统群产品与架构讨论：9 份讨论文档（总讨论、商品与库存关系修订、套餐策略、开发优先顺序、AI API 架构、AI 客服与 CRM 扩展、Stock Core 部署包装、自用租户只计量不扣费、Billing Hub 差距分析）加 `DECISIONS.md`（现行决定索引，含被取代的旧规则）；**先读 `DECISIONS.md`，不要直接按讨论文档正文执行**；尚无应用代码；2026-11-21 建为 GitHub **私有**仓库 `kelvinpang90/acuven_hub`（多台电脑同步），`inventory/` 下放 Inventory 的三份私有台账（平台接入、支付商户、TikTok 拒审核对，含经营信息，不进公开的 Inventory 仓库） |
| acuven_inventory | Python 服务（已并入 Core，已归档） | **2026-11-23 Kelvin 定并入 `acuven_stock_core` 并深度融合（acuven_hub `DECISIONS.md` C-21；Core 契约 0.22 同日批准，PR #189 `ec59d2a`）：本仓库不再开发，INVENTORY-TASK-001～004 不交给 OpenClaw。2026-11-26 Kelvin 定提前撤下：README 写明已并入（PR #4 `fd565a8`）；VPS 上的容器、镜像、应用目录、infra_mysql 的 `acuven_inventory` 库与账号已删，nginx vhost 改名为 `.disabled-2026-11-26` 停用（vps_infra 本地副本同步）；Cloudflare DNS 记录保留，留给 Core 以后决定回调用哪个子域名。同日撤掉 GitHub 部署 secrets 与 `HEALTHCHECK_URL` 变量，仓库已设为 Archived（只读）。待办：删 GHCR 镜像包 `acuven_inventory-api`（gh 令牌缺 `delete:packages` 权限）。** 以下为并入前的描述：多渠道库存控制：只接 Acuven 自营 Shopee 与 TikTok Shop，库存数量记在 Stock Core，本服务管映射、安全库存、配额、平台连接、发布与对账。最小 V1 设计 `docs/V1_MINIMAL_DESIGN.md` 经 Kelvin 2026-11-21 批准（acuven_hub `DECISIONS.md` C-20、I-08：先走自营卖家开发者路线；真实网店延后；Inventory 担任 Core 里唯一的销售入口）。2026-11-21 从模板起步并推到**公开** GitHub 仓库 `kelvinpang90/acuven_inventory`（免费账号的私有仓库开不了分支保护）：FastAPI 骨架（健康检查、两个平台授权回调的固定地址，授权未实现）、CI（必需检查 `unit`、`integration`）、`deploy.yml`、`.platform/`（project_id `acuven_inventory`，任务 `INVENTORY-TASK-NNN`）。2026-11-23：后台登录设计补充 `docs/ADMIN_AUTH_DESIGN.md` 0.1 经 Kelvin 批准，登记 INVENTORY-TASK-001～004（数据、规则与服务、账号命令、接口，都是 ready，001 为当前计划第 1 条；PR #2，`957137f`），干净 `main` 上 `onboard check` 为 ready to onboard，尚未在控制面登记；同日首次部署上线（inventory.acuventech.com，健康检查报出 `957137f`，共享 infra_mysql 里的独立库 `acuven_inventory`）；`main` 的分支保护待 Kelvin 开 |
| acuven_stock_core | 独立服务（骨架阶段） | Acuven Stock Core：商品身份目录与基础库存账的唯一权威；2026-11-23 契约 0.22 经 Kelvin 批准（PR #189 `ec59d2a`）：Inventory 深度融合进来——生产实例上 Shopee、TikTok Shop 两个店是 Core 的平台入口，配额、安全库存与平台已售未扣是 Core 的状态，平台订单事件是 Core 自己的命令，一个后台、一套管理员登录（`docs/PLATFORM_CHANNELS.md`、`docs/ADMIN_AUTH.md`）；第 0、1 组实现任务已登记为 CORE-TASK-070～079（PR #190 `a0bbebe`，当前计划第 1 项是 077），第 2 组（配额与平台事件命令）已登记为 CORE-TASK-080～094（PR #191 `c412dc5`），第 3 组后端（后台登录与后台接口）已登记为 CORE-TASK-095～109（PR #192 `8757bb5`，任务里补的规则 Kelvin 2026-11-24 认可），第 4 组（平台对接 P4a～P4e，先用模拟适配器测）已登记为 CORE-TASK-110～127（PR #193 `a89dc8a`，补的规则 Kelvin 2026-11-24 认可；真实适配器 P4f、P4g 等平台获批再登），后台前端设计 `docs/ADMIN_FRONTEND.md` 0.2 与契约 0.24（人工模式“待生效”的判法）经 Kelvin 2026-11-24 批准（PR #195、#197），前端 F01～F21 与前端用到的后端缺口（含其余运营操作）已登记为 CORE-TASK-128～155（PR #196 `addaec4`，2026-11-26 合并；同时按设计预审修补了已登记的 107、117、118，120 拆出接口 155），依据契约 0.25（接管点不丢的订单按最早一条自动事件的平台时间判，PR #198 `f305677`，Kelvin 2026-11-26 批准）；129、130（前端骨架与 CI）由会话实现，合并后 Kelvin 把 `frontend` 设为必需检查，131 起才移进当前计划；独立常驻服务＋共享 infra_mysql 里的独立库。契约 `docs/CONTRACT_V1.md` 0.4 经 Kelvin 2026-11-10 批准（V1 先接公开网店 Demo 的 Demo Core 实例、RPO≤5 分钟、故障时封顶继续收款）。同日按模板起步：FastAPI 骨架（健康检查）、CI、deploy.yml、`.platform/`（project_id `stock_core`，任务 `CORE-TASK-NNN`，001/002 已过设计预审）；2026-11-11 推到公开 GitHub 仓库 `kelvinpang90/acuven_stock_core`（main 受保护，必需检查 `unit`、`integration`），同日 Demo Core 实例部署上线（`de1976d`，健康检查报出该提交；无公网入口）；PR 由另起的 Claude 独立审查、通过且 CI 绿后由 Claude 合并（Kelvin 2026-11-11 定）；2026-11-11 已在控制面登记（ACVDEV-TASK-131，PR #225，`auto_closeout` 随登记启用）并分配给 Worker（ACVDEV-TASK-132，PR #226，`windows-native`），本机 Worker 已建好、上报规划与就绪全部 ok，此后已由 Worker 跑过真实任务（2026-12-09 由 ACVDEV-TASK-208 暂停；2026-12-26 由 ACVDEV-TASK-232 恢复为 `pilot` + `windows-native`、重新开计划会话，Worker 计划任务已重新启用） |
| acuven_ai_api | Python 服务（已并入，待归档） | **已并入 `ai_billing_hub` 同一进程（acuven_hub `DECISIONS.md` E-17～E-20；AIH-TASK-056～075，2026-10-13～18 合并上线），AI 调用改由 `ai_billing_hub` 的 `POST /v1/messages` 提供；本仓库尚未归档、README 未更新。** 以下为并入前的描述：独立系统侧 AI API：各模块后端调用只读 AI 能力，本地用量 outbox 异步按 HMAC 契约接 `ai_billing_hub`；Billing Hub 第 3 阶段首条真实计费链路（内部计量 + PREPAID 测试租户两路验收）。公开 GitHub 仓库，main 受保护（必需检查 `tests`）；需求与计费设计 2026-10-09 批准；拟部署 VPS、用共享 MySQL，部署工作流待建；尚未接真实业务模块或生产计费凭据 |
| acuven_aichat | Python 服务 | 公司真实客服号的 WhatsApp AI 客服；区别于 acuven_chatbot（那个是给客户看的行业演示）。用自己的 Meta App 和公网 webhook（aicustomer.acuventech.com）直连 Meta，自己验签、收发；客服号截至 2026-10-04 尚未接入，没有真实流量 |
| acuven_crm_demo | Web 全栈（demo） | CRM 客户关系管理系统的 demo 项目：2026-10-12 由 `crm_os` 改名并定为 demo，不承载 Acuven 真实客户（acuven_hub `DECISIONS.md` A-18）；OpenClaw project_id 仍为 `crm_os`（2026-12-09 由 ACVDEV-TASK-208 暂停，2026-12-10 由 ACVDEV-TASK-209 恢复为 `pilot` + `windows-native`、Worker 计划任务重新启用，同日 ACVDEV-TASK-210 开计划会话、进工作日计划），VPS 目录、容器名、数据库名、域名都没改；rs-roof-pms 由它 fork 而来 |
| acuven_os | 静态网站 | Acuven Technology 公司官网（acuventech.com） |
| ai_billing_hub | Web 全栈 | 集中式 AI 计费平台（多租户用量计量 + 预付钱包 + 支付，MYR）。FastAPI + SQLAlchemy/Alembic + MySQL，前端 Vite + TypeScript；公开 GitHub 仓库，合并到 main 即自动部署生产。编号任务登记在 `.platform/tasks.yaml`，曾经 OpenClaw 在 Telegram 发起（2026-12-09 起 OpenClaw 暂停：ACVDEV-TASK-208 改为 `paused`、`worker: none`，Worker 计划任务已禁用，只剩项目 bot 里的大白话桌面任务）；2026-10-12 定将 `acuven_ai_api` 并入为同一进程的 AI 模块（身份统一为“租户×项目”，acuven_hub `DECISIONS.md` E-17～E-20），2026-10-13～18 已实施上线（`app/ai_api/`，通用调用接口 `POST /v1/messages`，AIH-TASK-056～075）；`acuven_crm_demo` 的 AI 功能经它调用模型 |
| acuven_chatbot | Web 全栈 | 2026-11-26 由 `ai_chatbot_demo` 改名，**本机目录仍叫 `ai_chatbot_demo`**；VPS 目录与容器名（`ai_chatbot*`）没改；控制面 project_id 为 `chatbot`。给客户看的行业 WhatsApp AI 客服演示（banking/food/hotel/realestate/retail/saas 六个行业）+ 实时展示工具调用的「导演台」控制台。2026-08-30 起自己持 Meta 凭据直连（Callback URL chatbot.acuventech.com/webhook/whatsapp），不再经网关 |
| ai_product_os | Python 爬虫 + AI | 爆品雷达——每周自动推送20款潜力科技品 |
| ai_search_os | AI Demo | CRM & ERP 自然语言查询助手（Claude Tool Use） |
| demo_os | Web 全栈（已下线） | Demo 展示网站（后台管理 + iframe 预览）。**2026-09-16 下线**（Kelvin：项目不再使用）：容器 `demo_os_backend` 与镜像已删，infra_nginx 里的 vhost 已注释，Cloudflare 上 demo 的 DNS 记录已于 2026-10-09 删除（域名不再解析）；数据保留在 VPS `/opt/demo_os/data` 与 infra_mysql 的 `demo_os` 库。仓库保留。2026-10-09 上 VPS 核实：无 demo_os 容器与镜像，`/opt/demo_os/data` 仍在（87M），infra_mysql 的 `demo_os` 库仍在（388K，alembic_version / categories / demos 三张表），nginx 下线注释仍在 |
| erp_os | Web 全栈 | 马来西亚中小企业 ERP Demo（支持 e-Invoice） |
| growth_os | Web 全栈（已弃用） | **2026-12-16 Kelvin 确认已弃用，不再开发。** 电商增长平台（多平台爬虫 + 数据分析）。本地 compose 自带 MySQL/Redis，未接共享基建、无公网域名。本机 `master` 有 1 个提交（`a44ee25`）未推送 |
| kelvin_peng_os_first | Python AI 选品 | 第一版 AI 选品工具（Shopee 爬虫 + 分析）；ai_product_os 的前身。无 git |
| lubricant_website | 网站（客户项目） | McInter World Wide 润滑油官网（mcinter.acuventech.com，报价单上写的是 Lsc Pro）：Astro 静态站（`site/`），中英双语 5 个主页面 + 32 款产品详情页。`deploy/deploy.sh` 一键上线（tar over ssh，原子替换）。2026-12-16 建为**公开** GitHub 仓库 `kelvinpang90/lubricant_website`，只含 `site/`、`deploy/`；`docs/`（报价、付款凭证、客户素材、内部待办 `TODO-internal.md`）与 `mockups/` 被忽略，只在本机，不要提交 |
| playbooks | 文档 | VPS 共享基础设施新项目部署 Playbook，随根目录仓库 `acuven_workspace` 公开；`ai_billing_hub-上线操作.md` 含安全信息，被忽略、只在本机，不要提交 |
| product_discovery | 空目录 | 早期探索，尚未开发 |
| profile_os | 前端 | Kelvin 个人作品集网站（React + Vite，kelvinpeng.com） |
| python | 脚本 | Python 学习与实验脚本集合 |
| rs-roof-pms | Web 全栈 + App | RS Roof Specialist 屋顶工程项目管理系统：12步施工流程、AutoCount 客户/单据同步、WhatsApp 出站通知、React Native + Expo 现场版 App（内部分发，不上架） |
| scripts | 运维脚本 | `check-new-projects.ps1`：Stop hook，检测未登记进本文件的新项目目录 |
| ta_os | 前端 | T&A Cross-Border Accounting 官网（马新跨境会计税务，ta-cba.com）。TanStack Start + React + Vite + shadcn，bun 构建 |
| vps_infra | 基础设施 | VPS 共享基建（nginx + MySQL + Redis） |
| whatsapp_gateway | Python 服务（已停用） | 原为多 demo 共用一个 Meta WhatsApp 号码的统一网关；**容器已于 2026-08-31 停用**，`acuven_chatbot` 与 `acuven_aichat` 均不再经过它。仓库保留，自身 README 尚未记录停用。本机 `master` 有 3 个文档提交未推送：推 `master` 会触发部署工作流、把容器重新启动，要推须带 `[skip ci]` |

根目录还散着几个一次性脚本（`ai_chatbot_task11_probe.py`、`erp_create_earbuds.py`、`live_check.py`），不属于任何项目。

---

## 基础设施关系

```
VPS (Ubuntu)
└── vps_infra (docker-compose)
    ├── infra_nginx      ← 所有域名的反向代理 + HTTPS（*.acuventech.com 通配符证书）
    ├── infra_mysql      ← 接入的项目共用（各自独立 db）
    └── infra_redis      ← 接入的项目共用（各自独立 db 编号）
        │
        ├── acuven_crm_demo  (crm.kelvinpeng.com / crm.acuventech.com，原 crm_os)
        ├── erp_os           (erp.kelvinpeng.com / erp.acuventech.com)
        ├── ai_search_os     (aisearch.kelvinpeng.com / aisearch.acuventech.com)
        ├── demo_os          (demo.acuventech.com，已于 2026-09-16 下线)
        ├── acuven_chatbot   (chatbot.acuventech.com)
        ├── rs-roof-pms      (rsroofpms.acuventech.com)
        ├── whatsapp_gateway (whatsappgateway.acuventech.com，已于 2026-08-31 停用)
        ├── acuven-shop      (shop.acuventech.com)
        ├── acuven_aichat    (aicustomer.acuventech.com，Meta 客服号 webhook；客服号尚未接入)
        └── acuven_inventory (inventory.acuventech.com，2026-11-23 上线骨架，2026-11-26 撤下：容器、库已删，vhost 停用，DNS 保留)

静态站（rsync 到 /srv/sites/，由 infra_nginx 直接托管）
        ├── acuven_os          (acuventech.com)
        ├── profile_os         (kelvinpeng.com)
        ├── ta_os              (ta-cba.com)
        └── lubricant_website  (mcinter.acuventech.com)
```

**WhatsApp 链路**：`whatsapp_gateway` 已于 2026-08-31 停用，不再是现行链路。现在是两条互相独立的直连线，各自持有自己的 Meta 凭据、自己收 webhook 并验签、自己调 Graph API 发送：
- 演示线：`acuven_chatbot`（2026-08-30 起；Callback URL `chatbot.acuventech.com/webhook/whatsapp`）。
- 公司客服线：`acuven_aichat`（自己的 Meta App；webhook `aicustomer.acuventech.com/webhook/whatsapp`；客服号尚未接入）。

新增需要 WhatsApp 的项目 = 该项目自建 Meta 应用与凭据并直连，不要再往网关注册表加条目。以上依据各项目 README / 任务记录（`acuven_aichat/README.md`、`acuven_chatbot` 仓库的 `tasks/todo.md`），未登录 VPS 核实容器当前状态。

**OpenClaw 现状（2026-12-26）**：接 Worker、进工作日计划的是 `chatbot`（仓库 `acuven_chatbot`）、`crm_os`（2026-12-10 由 ACVDEV-TASK-209 恢复，PR #318 `f751cbb`；同日 ACVDEV-TASK-210 开计划会话，PR #320 `7d4e09c`，都已部署，本机配置加了 `register_enabled`）与 `stock_core`（2026-12-26 由 ACVDEV-TASK-232 恢复，PR #362 `c0f886f`，同日部署控制 API 与 Worker；没有加回 `standing_approvals`，也没有开 `queue_later`，只做「当前计划」里的任务）。`ai_billing_hub`、`acuven_shop` 由 ACVDEV-TASK-208（PR #316 `996732b`，2026-12-09 Kelvin 定只专注 chatbot，同日部署控制 API 与 Worker）改为 `paused` + `worker: none`、去掉计划会话（当时一并暂停的 `crm_os`、`stock_core` 已恢复），`开启` 以项目状态拒绝；本机计划任务 `AcuvenOpenClawWorker`、`-acuven_shop` 已禁用（未删，本地配置保留），它们自己 bot 里的大白话桌面任务照常可用。下面是暂停前的接入经过，恢复某个项目的做法写在控制面登记表它那一条的备注里。

**OpenClaw 链路**：Telegram → OpenClaw（独立控制主机）→ `acuven-openclaw-control-plane` 的控制 API
→ 本机 Windows Worker（每个项目一个计划任务、一份本地配置，每分钟领一次任务；同项目串行、不同项目并行，ACVDEV-TASK-056，
2026-09-29 起）在各自的工作目录（`ai_billing_hub` 用 `E:\projects\.acuven-openclaw-worktrees`，`acuven_shop` 用
`E:\projects\.acuven-openclaw-worktrees-shop`，`crm_os` 用 `E:\projects\.acuven-openclaw-worktrees-crm`，`stock_core` 用 `E:\projects\.acuven-openclaw-worktrees-stock-core`）下的 `<项目>\<run_id>` 里实现、开 Draft PR。目前登记并分配给 Worker 的有 `ai_billing_hub` 和 `acuven_shop`（后者 2026-09-29 由 ACVDEV-TASK-054 启用，Worker 已上报规划与就绪；首次真实运行待 Kelvin 授权）。第三个项目 `crm_os`（仓库 `acuven_crm_demo`，2026-10-12 改名）：控制面登记 PR #137（ACVDEV-TASK-090，`worker: none`）与分配 PR #138（ACVDEV-TASK-091，`windows-native`）2026-10-10 评审通过并已合并（`9bb5cde`），同日控制 API 部署到 `9bb5cde`（库 v30）、Worker 部署检出切到 `9bb5cde`；同日建好本机 Worker（`worker_id` `windows-crm`、计划任务 `AcuvenOpenClawWorker-crm_os`，实现与评审都用 Claude Code），Worker 已上报规划与就绪（全部 ok）；首次真实运行待 Kelvin 授权。Kelvin 2026-10-10 接受最多三个项目并行，暂不做主机资源感知（009D K3）；093 时放宽到最多四个。第四个项目 `stock_core`（仓库 `acuven_stock_core`）：登记 PR #225（ACVDEV-TASK-131，`worker: none`，`auto_closeout: true`）与分配 PR #226（ACVDEV-TASK-132，`windows-native`）2026-11-11 评审通过并已合并（`3e847ae`），同日控制 API 部署到 `3e847ae`、Worker 部署检出切到 `3e847ae`；同日建好本机 Worker（`worker_id` `windows-stock-core`、计划任务 `AcuvenOpenClawWorker-stock_core`，实现与评审都用 Claude Code，`check_win32k` 登记 `lint.check`、`format.check`），Worker 已上报规划与就绪（全部 ok）；首次真实运行待 Kelvin 批准。第五个项目 `chatbot`（仓库 `acuven_chatbot`，2026-11-26 由 `ai_chatbot_demo` 改名）：登记 PR #302（ACVDEV-TASK-198，`worker: none`，`auto_closeout: true`）2026-11-27 合并（`cee8f43`），同日控制 API 部署到 `cee8f43`、线上 PROJECTS.md 已同步；分配前置条件 `CHATBOT_ENV=demo` 已由 Kelvin 2026-11-27 核实；分配 PR #305（ACVDEV-TASK-201，`windows-native`，同时退役同仓库的 `ai_chatbot_demo` 发现条目、桌面任务并入 `chatbot`）2026-11-28 评审通过并已合并（`141f63e`），同日控制 API 部署到 `141f63e`、线上 PROJECTS.md 与 MEMORY.md 已同步、Worker 部署检出切到 `141f63e`；同日建好本机 Worker（`worker_id` `windows-chatbot`、计划任务 `AcuvenOpenClawWorker-chatbot`，检查用 Python 3.13 与 CI 对齐，`check_win32k` 登记 `lint.check`），Worker 已上报规划与就绪（全部 ok），桌面代理改经 Worker 配置对应 `chatbot`；首次真实运行待 Kelvin 批准；2026-11-30 自己的项目 bot 已开（`ACUVEN_TELEGRAM_BOT_TOKEN_CHATBOT`，控制 API 重建容器读入，收发已验证）；vps_infra 部署串行化名单早已列着它（旧名 `ai_chatbot_demo`，2026-11-15 上线，持锁标签 `acuven_chatbot`），2026-11-30 由 vps_infra PR #9（`2456ef6`）改成新名字。Worker 跑检查用的 Python（本地配置 `check_executables.python`）2026-11-11 起与各项目 CI 对齐：`ai_billing_hub`、`acuven_shop`、`stock_core` 用 3.12，`crm_os` 用 3.11（此前都用 3.14；Worker 程序本身仍用 3.14）。起因：`stock_core` 的 CORE-TASK-001（PR #5）在本机 3.14 下测试全绿，到 CI 的 3.12 却失败（frozen + slots 的 dataclass 在 3.12 有已知缺陷）。各解释器都装了对应项目的运行与 dev 依赖；改前的配置在部署检出里留有 `bak-pre-py312-*`、`bak-pre-py-align-*` 备份。项目 CI 换 Python 版本时，同步改该项目 Worker 的配置，并给对应解释器装依赖。控制面开发在它自己的目录里另开会话，不在业务仓库里做。

## 开发规范

所有子项目共享 **12条规则**（见各子项目 CLAUDE.md），核心原则：

1. **先想清楚再写代码** — 歧义时列出多种理解，拿不准就问
2. **简洁至上** — 最少代码解决问题，不写投机性代码
3. **精准手术式修改** — 只动必须动的地方，不顺手优化
4. **以目标驱动执行** — 定义成功标准，迭代直到验证通过
5. **只改文档的提交不跑全量测试**（Kelvin 2026-11-19）— 改动的文件全是 Markdown 等纯文档、不碰代码、配置、`.platform/`、工作流时，只跑会读这些文档的检查（项目里有的话：生成片段核对、文本卫生、源码里写到被改文件名的测试）；没有这类检查就不跑测试。照实说「只跑了相关检查」，不说「测试通过」。项目自己的 CLAUDE.md 写了更细的做法时以它为准
6. **页面先出视觉稿**（Kelvin 2026-12-18）— 所有项目凡是新页面、或看得出变化的页面改动，先出视觉稿（桌面与手机两种宽度、主要状态）给 Kelvin 确认，确认后才登记为 `ready` 或动手写；文字版设计获批不等于外观获批。确认后的视觉稿放进该项目仓库的 `docs/design/`，任务里点名照哪几张做。不改外观的前端改动不用出

## 跨项目开会话

在一个项目的会话里给**另一个项目目录**开会话（`start_session`）后，立刻把它移到顶层（`detach_session`）（Kelvin 2026-10-12 定）。
- 原因：不移的话，子会话在左栏嵌套在发起会话下，显示在发起方的项目里，到它自己的项目下找不到。
- 代价：发起会话收不到它结束的通知，归档时也不连带；要结果就去那个会话看，或用 `list_sessions` 查。
- 同一项目目录（含其 worktree）里的子会话照常嵌套，不移。

> 本文件与同目录 `AGENTS.md` 是同一份内容的两个副本（分别给 Claude Code / Codex），改一个记得同步另一个。
>
> `E:\projects` 根目录本身是**公开** GitHub 仓库 `kelvinpang90/acuven_workspace`（Kelvin 2026-12-16 定），`.gitignore` 用白名单只收这两个文件、`scripts/`、`playbooks/`。不要往这些文件里写密钥、服务器 IP、账号安全状况或客户隐私；不要在根目录跑 `git clean`（会删掉没有 git 的目录）。
