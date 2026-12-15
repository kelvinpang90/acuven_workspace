# 新项目部署到 VPS 共享栈 Playbook

> 适用：单 VPS + Docker Compose 编排的共享基础设施（nginx + mysql + redis），新项目复用这套栈，用 Cloudflare Origin Cert + GitHub Actions 持续部署。
>
> 首次落地的样板项目：CRM (`crm.kelvinpeng.com`)。本文档基于其全过程提炼。

---

## 0. 前置假设（一次性确认，所有项目共用）

| 项目 | 现状 |
|------|------|
| VPS 网络拓扑 | 双 docker network：`proxy_net`（nginx 在）+ `data_net`（mysql/redis 在） |
| 共享容器 | `infra_nginx`（nginx:alpine）+ `infra_mysql`（mysql:8.0）+ `infra_redis`（redis:7-alpine） |
| nginx 挂载 | `/srv/infra/nginx/conf.d:/etc/nginx/conf.d:ro` + `/srv/infra/nginx/certs:/etc/nginx/certs:ro` + `/srv/infra/nginx/nginx.conf:/etc/nginx/nginx.conf:ro` |
| DNS | Cloudflare 托管，所有子域默认走代理（橙云）+ SSL/TLS = Full (strict) |
| 证书 | Cloudflare Origin Cert（15 年）放在 `/srv/infra/nginx/certs/<domain>/{fullchain,privkey}.pem` |
| 镜像仓库 | GHCR（`ghcr.io/<gh_user>/<repo>-<service>:latest`） |
| 部署用户 | `ubuntu`（uid 1000 非 root，sudo 可用） |

如果上面有任何一项**还没就绪**，先去把那一项补齐再开始。

---

## 1. 命名约定（开新项目时先填）

| 变量 | 示例 |
|------|------|
| `PROJECT` | `crm_os` |
| `DOMAIN` | `crm.kelvinpeng.com` |
| `APP_DIR` | `/opt/crm_os` |
| `DB_NAME` | `crm_os` |
| `DB_USER` | `crm_user` |
| `IMAGE_PREFIX` | `ghcr.io/kelvinpang90/crm_os` |

下文出现这些占位符直接替换。

---

## 2. 阶段 A — 项目代码侧（本地完成）

### A.1 项目结构

```
<PROJECT>/
├── backend/                  # 有 Dockerfile
├── frontend/                 # 有 Dockerfile
├── docker-compose.yml        # 见 §A.2
├── .env.example              # 模板（进 Git）
├── .gitignore                # 必须含 .env, .venv, node_modules
└── .github/workflows/deploy.yml   # 见 §A.4
```

### A.2 `docker-compose.yml` 模板

```yaml
networks:
  proxy_net:
    external: true
    name: proxy_net
  data_net:
    external: true
    name: data_net

services:
  backend:
    image: <IMAGE_PREFIX>-backend:latest
    build: ./backend
    env_file: .env
    environment:
      - DB_HOST=infra_mysql
      - REDIS_URL=redis://infra_redis:6379/0
    networks: [proxy_net, data_net]
    restart: unless-stopped
    command: uvicorn app.main:app --host 0.0.0.0 --port 8000

  frontend:
    image: <IMAGE_PREFIX>-frontend:latest
    build: ./frontend
    networks: [proxy_net]
    restart: unless-stopped
```

要点：
- **不写 mysql/redis/nginx 服务**（共享栈已提供）
- **`networks` 用 external**，名字必须和 VPS 上的网络一致
- **backend 双挂网**：`proxy_net` 让 nginx 反代到，`data_net` 让它连 mysql/redis
- **frontend 单挂 `proxy_net`**：不需要直连 DB

### A.3 `.env.example` 模板

照搬实际 `.env` 但**所有值清空或写假占位**。`.env` 本身永远不进 Git。

### A.4 `.github/workflows/deploy.yml` 模板

```yaml
name: Deploy

on:
  push:
    branches: [master, main]
    paths:                                # 只有代码 / 构建配置改了才部署
      - 'backend/**'
      - 'frontend/**'
      - 'docker-compose.yml'
      - '.github/workflows/deploy.yml'
  workflow_dispatch:                      # Actions 页面手动触发兜底

concurrency:
  group: deploy-${{ github.ref }}
  cancel-in-progress: false

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      packages: write
    steps:
      - uses: actions/checkout@v4
      - id: meta
        run: echo "owner=$(echo '${{ github.repository_owner }}' | tr '[:upper:]' '[:lower:]')" >> "$GITHUB_OUTPUT"
      - uses: docker/setup-buildx-action@v3
      - uses: docker/login-action@v3
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}
      - uses: docker/build-push-action@v5
        with:
          context: ./backend
          push: true
          tags: |
            ghcr.io/${{ steps.meta.outputs.owner }}/<PROJECT>-backend:latest
            ghcr.io/${{ steps.meta.outputs.owner }}/<PROJECT>-backend:${{ github.sha }}
          cache-from: type=gha,scope=backend
          cache-to: type=gha,mode=max,scope=backend
      - uses: docker/build-push-action@v5
        with:
          context: ./frontend
          push: true
          tags: |
            ghcr.io/${{ steps.meta.outputs.owner }}/<PROJECT>-frontend:latest
            ghcr.io/${{ steps.meta.outputs.owner }}/<PROJECT>-frontend:${{ github.sha }}
          cache-from: type=gha,scope=frontend
          cache-to: type=gha,mode=max,scope=frontend

  deploy:
    needs: build
    runs-on: ubuntu-latest
    steps:
      - uses: appleboy/ssh-action@v1.0.3
        with:
          host: ${{ secrets.VPS_HOST }}
          username: ${{ secrets.VPS_USER }}
          key: ${{ secrets.VPS_SSH_KEY }}
          port: ${{ secrets.VPS_PORT }}
          # 默认 10m；主机部署锁最多要先等 5 分钟，留出余量，别在部署中途切断 SSH
          command_timeout: 13m
          script: |
            set -e
            # 主机级部署锁（必须，约定见 vps_infra README「部署串行化」）：本主机上各项目的部署一个接一个跑，
            # 防止别的项目的 image prune 撞上本项目的 pull。锁覆盖整个脚本，shell 退出时释放。
            # 每行必须是一条完整命令（开 script_stop 时会在每行后插入退出码检查）；command exec 让打开失败时不至于直接退出 shell。
            { command exec 9>>/run/lock/acuven-deploy.lock; } 2>/dev/null || { command exec 9</run/lock/acuven-deploy.lock; } 2>/dev/null || { echo "cannot open the host deploy lock; nothing has been changed"; exit 1; }
            flock -n 9 || { echo "another deploy holds the host lock ($(head -1 /run/lock/acuven-deploy.lock 2>/dev/null)); waiting up to 300s"; flock -w 300 9; } || { echo "the host deploy lock was not free within 300s; nothing has been changed (re-run this job)"; exit 1; }
            printf '%s %s pid=%s since=%s\n' <PROJECT> "${{ github.sha }}" "$$" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" 2>/dev/null >/run/lock/acuven-deploy.lock || true
            echo "holding the host deploy lock"
            cd <APP_DIR>
            git pull --ff-only
            echo "${{ secrets.GITHUB_TOKEN }}" | docker login ghcr.io -u ${{ github.actor }} --password-stdin
            docker compose pull
            docker compose up -d --remove-orphans
            docker compose exec -T backend alembic upgrade head    # 视项目调整
            docker logout ghcr.io
            docker image prune -f
```

> **锁那几行不要删、不要改路径**：等锁超时会在动任何东西之前失败，重跑该 job 即可。部署成功后在 Actions 日志里应能看到 `holding the host deploy lock`。
> 上线后把项目加进 vps_infra README「部署串行化」的参与方表。

### A.5 **推 Git 前的本地自检**（重要，省 CI 重跑）

```bash
# 前端
cd frontend
npm install
npx tsc --noEmit                  # TS 必须 0 error
npm run build                     # vite build 必须过
cd ..

# 后端（如有 lint/类型检查）
cd backend
ruff check .   # 或 flake8
cd ..

# docker compose 配置语法
docker compose config > /dev/null
```

> CRM 部署翻车的根因：本地有 2 个预存的 TS 错误（`TaskReminder.tsx` Priority 类型比对中文字面量），CI strict mode 直接挂。**本地 `tsc --noEmit` 0 error 才能推**。

---

## 3. 阶段 B — VPS 一次性准备

### B.1 项目目录

```bash
sudo mkdir -p <APP_DIR>
sudo chown ubuntu:ubuntu <APP_DIR>
ls -la <APP_DIR>
```

> 不要在 `/opt/` 用普通用户跑 `mkdir` —— `/opt` 是 root 拥有，权限拒绝。

### B.2 拉代码（**不动 `.env` 写法**）

如果目录是空：

```bash
cd <APP_DIR>
git clone https://github.com/<gh_user>/<PROJECT>.git .
```

如果目录已有 `.env`（你提前写好的）：

```bash
cd <APP_DIR>
git init
git remote add origin https://github.com/<gh_user>/<PROJECT>.git
git fetch origin master
git checkout -b master origin/master
```

这种写法 `.env` 是未跟踪文件，不会被 checkout 覆盖。

### B.3 写 `.env`

```bash
cd <APP_DIR>
cp .env.example .env
chmod 600 .env
nano .env
```

生成密钥：
```bash
openssl rand -hex 32       # SECRET_KEY
openssl rand -base64 24    # DB_PASSWORD
```

⚠️ **绝不把这些值写进 Git 仓库的任何文件**（DEPLOY.md / README / 配置示例都不行）。

### B.4 mysql 建库建用户

```bash
docker exec -it infra_mysql mysql -uroot -p
```

```sql
CREATE DATABASE IF NOT EXISTS <DB_NAME> CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '<DB_USER>'@'%' IDENTIFIED BY '<password from .env>';
GRANT ALL PRIVILEGES ON <DB_NAME>.* TO '<DB_USER>'@'%';
FLUSH PRIVILEGES;
EXIT;
```

验证：
```bash
docker exec infra_mysql mysql -u<DB_USER> -p<DB_PASSWORD> -e "SELECT 1;"
```

---

## 4. 阶段 C — 证书（Cloudflare Origin Cert）

### C.1 在 CF 控制台签证书（如果已有 `*.<root>` 通配符证书可跳过）

1. CF → 选根域 → **SSL/TLS → Origin Server → Create Certificate**
2. RSA 2048，hostnames `<DOMAIN>` 和 `*.<root>`，15 years → Create
3. 复制 **Origin Certificate** 和 **Private Key** 文本（弹窗关掉后再也看不到 key）

### C.2 上传到 VPS

```bash
sudo mkdir -p /srv/infra/nginx/certs/<DOMAIN>
sudo nano /srv/infra/nginx/certs/<DOMAIN>/fullchain.pem    # 粘贴 Origin Certificate
sudo nano /srv/infra/nginx/certs/<DOMAIN>/privkey.pem      # 粘贴 Private Key
sudo chmod 600 /srv/infra/nginx/certs/<DOMAIN>/privkey.pem
sudo chmod 644 /srv/infra/nginx/certs/<DOMAIN>/fullchain.pem
```

### C.3 CF 后台 SSL 模式

SSL/TLS → Overview → **Full (strict)**（一次设好，所有子域都受益）。

> 不要用 Let's Encrypt + Cloudflare 代理的组合 —— LE HTTP-01 验证会被 CF 拦截。如果一定要用 LE 且开 CF 代理，得走 DNS-01 challenge + CF API token，比 Origin Cert 麻烦得多。

---

## 5. 阶段 D — nginx vhost

写 `/srv/infra/nginx/conf.d/<PROJECT>.conf`：

```nginx
upstream <PROJECT>_backend {
    server backend:8000 max_fails=2 fail_timeout=10s;
    keepalive 32;
}

server {
    listen 80;
    server_name <DOMAIN>;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    http2 on;
    server_name <DOMAIN>;

    ssl_certificate     /etc/nginx/certs/<DOMAIN>/fullchain.pem;
    ssl_certificate_key /etc/nginx/certs/<DOMAIN>/privkey.pem;

    client_max_body_size 20M;

    location / {
        proxy_pass http://frontend:80;
        proxy_set_header Host $host;
    }

    location /api/ {
        proxy_pass http://<PROJECT>_backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_http_version 1.1;
        proxy_set_header Connection "";
        proxy_read_timeout 60s;
    }
}
```

注意事项：
- **`upstream` 块名不能跟其他项目重复**（用 `<PROJECT>_backend` 隔离）
- 证书路径用容器内路径 `/etc/nginx/certs/...` 不是宿主机的 `/srv/infra/nginx/certs/...`
- **`listen 443 ssl http2` 是 nginx 1.25+ 弃用语法**，要拆成 `listen 443 ssl;` + 单独 `http2 on;`
- **写完先别 reload nginx** —— upstream 里 `backend` / `frontend` 主机名在容器没起来之前解析不到，reload 会让整个 nginx 启不来

---

## 6. 阶段 E — GitHub 仓库设置

### E.1 启用 workflow 写权限

GitHub 仓库 → **Settings → Actions → General → Workflow permissions → Read and write permissions**

### E.2 添加 Repository Secrets

仓库 → **Settings → Secrets and variables → Actions**：

| Name | Value |
|------|-------|
| `VPS_HOST` | VPS IP（真实值不写进本文件：本仓库公开） |
| `VPS_USER` | `ubuntu` |
| `VPS_SSH_KEY` | VPS 上 `ssh-keygen -t ed25519 -f ~/.ssh/gha_deploy -N ""` 生成的**私钥**全文 |
| `VPS_PORT` | `22` 或实际端口 |

VPS 上把对应公钥追加到 authorized_keys：
```bash
cat ~/.ssh/gha_deploy.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### E.3 创建 GHCR 拉取用的 PAT

仓库镜像默认 private，VPS 需要 PAT 才能 pull：

1. GitHub → 头像 → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new
2. Note: `<PROJECT> ghcr pull`
3. Expiration: 90 days 或 No expiration（自己定）
4. Scopes 只勾 **`read:packages`**（最小权限）
5. 生成后立即复制（关页面就再也看不到）

### E.4 VPS 登 GHCR

```bash
cd <APP_DIR>
read -s -p "Paste your PAT: " GHCR_PAT
echo "$GHCR_PAT" | docker login ghcr.io -u <gh_user> --password-stdin
unset GHCR_PAT
```

应输出 `Login Succeeded`。这是一次性操作，docker 会把凭据存到 `~/.docker/config.json`。

> 用 `read -s` + stdin + unset 是为了避免 PAT 进 bash history / 进程列表 / 环境变量残留。

---

## 7. 阶段 F — 首次部署

### F.1 触发首次 GHA 构建

本机：
```bash
git commit --allow-empty -m "trigger first build"
git push
```

去 GitHub Actions 页面看：
- `build` job 必须 ✅（说明镜像已推到 GHCR）
- `deploy` job 可能 ❌（如果 secrets 还没配齐），不影响下面手动跑

### F.2 VPS 上手动拉起

```bash
cd <APP_DIR>
docker compose pull       # 从 GHCR 拉最新镜像
docker compose up -d      # 启动 backend + frontend
docker compose ps         # 应该都 running
```

如果 `pull` 报 `unauthorized` → 回 §E.4 重新登 GHCR。
如果 `up -d` 后容器立刻退出 → `docker compose logs backend` 看异常。

### F.3 数据库迁移 + 种子

```bash
docker compose exec backend alembic upgrade head
docker compose exec backend python seed.py        # 视项目
```

### F.4 现在才 reload nginx

backend / frontend 容器已在 proxy_net 上，nginx 能解析主机名了：

```bash
docker exec infra_nginx nginx -t           # 应输出 syntax ok / test successful
docker exec infra_nginx nginx -s reload
```

### F.5 浏览器验证

打开 `https://<DOMAIN>`：
- 看到登录页 → ✅
- 502 → backend 没起，看 `docker compose logs backend`
- 525/526 → CF SSL 模式不是 Full (strict)，或证书路径不对
- 网页内容是 nginx 默认页 → 大概率走到其他 vhost 了，检查 server_name

---

## 8. 阶段 G — 验证持续部署

本机改一行代码（哪怕只是注释），提交推送：

```bash
git commit -am "test deploy"
git push
```

GitHub Actions 页面：
- `build` ✅ → 镜像新版本推到 GHCR（tag 是新 commit SHA）
- `deploy` ✅ → SSH 进 VPS 自动 `pull` + `up -d` + 迁移

`deploy` 那一步如果失败：
- 看错误。常见：`Permission denied (publickey)` → 公钥没加到 authorized_keys，或 secret 里粘贴的私钥不完整（少了 BEGIN/END 行）

成功之后 **VPS 上完全不用再 SSH**，本地 push 就是部署。

---

## 9. 踩过的坑（按发生顺序）

| 坑 | 现象 | 原因 | 解法 |
|----|------|------|------|
| `/opt/<dir>` 建不了 | `mkdir: Permission denied` | `/opt` 是 root 拥有 | `sudo mkdir + sudo chown` |
| `git clone .` 报错 | `destination path '.' already exists and is not an empty directory` | 目录里有 `.env` 等已存在文件 | 改用 `git init + remote add + fetch + checkout` |
| `docker exec infra_nginx certbot` 失败 | `executable not found in $PATH` | nginx:alpine 没装 certbot | 用宿主机 certbot，或干脆走 Origin Cert |
| Let's Encrypt 申请失败 | 验证打不到 80 端口 | DNS 走了 Cloudflare 代理 | 用 Cloudflare Origin Cert（推荐） |
| nginx 启动崩 | `host not found in upstream "backend:8000"` | CRM 容器还没起 nginx 已 reload | 先 `docker compose up -d` 再 reload nginx |
| nginx 启动崩 | `cannot load certificate /etc/letsencrypt/...` | 配置路径写成宿主机路径 | 改成容器内路径 `/etc/nginx/certs/...` |
| nginx warn | `listen ... http2 directive is deprecated` | 1.25+ 弃用语法 | 拆成 `listen 443 ssl;` + `http2 on;` |
| CI build 挂 | TS 报错 `error TS2367` | 项目里有遗留 TS 错误，本地 vite dev 不严格但 CI 严格 | 推前跑 `npx tsc --noEmit` 0 error |
| SECRET_KEY 误填进 DEPLOY.md | 真实密钥进了 Git | 占位符表填了真值 | 立即重生成新密钥 + 回滚文档 |
| Cloudflare 出错 525 | SSL 握手失败 | SSL 模式不是 Full (strict) | CF SSL/TLS → Overview 改 Full (strict) |

---

## 10. 日常运维速查

```bash
# 看所有 CRM 服务
cd <APP_DIR> && docker compose ps

# 看 backend 日志
docker compose logs -f --tail=200 backend

# 手动迁移
docker compose exec backend alembic upgrade head

# 改了 .env 后只重启 backend
docker compose restart backend

# nginx 配置改了，测试再 reload（永远不要 reload 没测过的）
docker exec infra_nginx nginx -t && docker exec infra_nginx nginx -s reload

# 看 mysql 大小
docker exec infra_mysql mysql -uroot -p -e "SELECT table_schema AS db, ROUND(SUM(data_length+index_length)/1024/1024,1) AS mb FROM information_schema.tables GROUP BY table_schema;"

# 回滚到上个 commit 的镜像
SHA=<good_sha>
docker pull <IMAGE_PREFIX>-backend:$SHA
docker pull <IMAGE_PREFIX>-frontend:$SHA
docker tag <IMAGE_PREFIX>-backend:$SHA <IMAGE_PREFIX>-backend:latest
docker tag <IMAGE_PREFIX>-frontend:$SHA <IMAGE_PREFIX>-frontend:latest
docker compose up -d
```

---

## 11. 新项目首发 checklist（从这里开始）

复制下面这块到新项目的 `tasks/todo.md`，逐项打勾：

```
[ ] 项目本地 npx tsc --noEmit 0 error / lint 干净
[ ] 项目根有 docker-compose.yml（用 external networks）
[ ] 项目根有 .env.example
[ ] .gitignore 含 .env
[ ] .github/workflows/deploy.yml 就位
[ ] 推送一次确认 GHA build 绿
[ ] CF 上 DNS A 记录指向 VPS IP，开代理
[ ] CF Origin Cert 上传到 /srv/infra/nginx/certs/<DOMAIN>/
[ ] CF SSL/TLS = Full (strict)
[ ] VPS sudo mkdir + chown <APP_DIR>
[ ] mysql 建库 / 建用户 / 授权
[ ] VPS .env 写好（密码强）
[ ] /srv/infra/nginx/conf.d/<PROJECT>.conf 写好（**不 reload**）
[ ] VPS docker login ghcr.io（用 PAT）
[ ] VPS docker compose pull && up -d
[ ] alembic upgrade head（或对应迁移）
[ ] docker exec infra_nginx nginx -t 通过
[ ] docker exec infra_nginx nginx -s reload
[ ] 浏览器访问 https://<DOMAIN> 看到登录页
[ ] GH Repo Settings → Workflow permissions = Read/write
[ ] GH Repo Secrets: VPS_HOST/USER/SSH_KEY/PORT
[ ] VPS authorized_keys 加 gha_deploy 公钥
[ ] 推一个空 commit 验证 deploy job 也绿
```

---

*文档版本：基于 crm_os 项目首次部署（2026-05-11）。后续新项目部署后如有新坑，回头补 §9。*
