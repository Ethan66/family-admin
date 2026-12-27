# 家序 · 家庭管理后台

一个支持多家庭租户隔离的家庭资料管理系统。Windows 和 Ubuntu 桌面端共用 `desktop/` 中的页面、样式和业务逻辑。后端位于 `server/`，原 Web 管理端保留在 `web/`，不再作为当前交付入口。

## 功能

- 家庭概览、收入支出、家庭管理和审计日志
- 桌面端扫描本机照片、影片、Markdown/TXT 笔记和图片/PDF 试卷
- 扫描只建立索引，不上传原件。用户主动整理照片时可以改名、移动或移入系统回收站
- 一个家庭对应一个租户，业务数据和图片文件均按家庭隔离
- 普通成员只能修改或删除本人创建的数据
- 超级管理员管理家庭和成员账号，并可选择家庭读写业务数据
- 学习笔记仅支持本地扫描和只读预览，不提供新增、编辑

## 角色与权限

目前只有超级管理员和普通家庭成员两种角色：

| 功能 | 超级管理员 | 普通家庭成员 |
|---|---|---|
| 家庭管理、审计日志 | 可以使用 | 无权访问 |
| 查看业务数据 | 选择家庭后，可查看该家庭全部数据 | 只能查看所属家庭的数据 |
| 新增业务数据 | 选择家庭后可以新增 | 可以在所属家庭新增 |
| 修改、删除业务数据 | 可管理所选家庭的全部记录 | 只能管理自己创建的记录 |

两种角色都可以修改自己的密码。

## 桌面端开发

Windows 开发环境需要 Node.js、Rust stable、Visual Studio 2022 Build Tools（Desktop development with C++）和 Windows 10 x64 1803 及以上。Ubuntu 的依赖和命令见下方「Ubuntu 桌面版」。

```shell
cd desktop
npm install
npm run tauri:dev:local
```

登录页只填写账号和密码，Java 服务地址由启动模式决定：

- `local` 模式固定访问本机 `http://localhost:8080/api`。
- `server` 模式读取 `VITE_API_BASE_URL`，支持 HTTP 和 HTTPS；公网使用建议选择 HTTPS。

连接服务器进行开发时，先复制并修改服务器配置：

```powershell
Copy-Item .env.server.example .env.server
npm run tauri:dev:server
```

`.env.server` 示例：

```dotenv
VITE_API_BASE_URL=https://family.example.com/api
```

`.env.server` 只保存在本机，不提交到代码仓库。`VITE_API_BASE_URL` 是打包后用户可见的公开配置，不能在其中填写密钥或 Token。

桌面端资源索引按家庭保存在 `FamilyAdmin/families/<familyId>/resource-index.json`。Windows 的基准目录是 `%APPDATA%`，Ubuntu 是 `$XDG_CONFIG_HOME`（默认 `~/.config`）。照片资料还会写入照片根目录的 JSON。换电脑后需在新系统重新选择本机目录并扫描。

### 构建 Windows 安装包

```shell
cd desktop
npm run lint
npm run typecheck
npm run test

# 打包连接本机 Java 服务的版本
npm run tauri:build:local

# 打包连接服务器的版本（需先配置 .env.server）
npm run tauri:build:server
```

NSIS 安装包生成到 `desktop/src-tauri/target/release/bundle/nsis/`。

### Ubuntu 桌面版

以 Ubuntu 24.04 LTS x86_64 为构建环境。先安装 Node.js 24 和 Rust stable，再在 Ubuntu 上从仓库根目录执行以下命令。请在 Ubuntu 上独立安装依赖，避免直接复用 Windows 的 `node_modules`。

```bash
sudo apt update
sudo apt install -y build-essential curl wget file pkg-config libwebkit2gtk-4.1-dev \
  libssl-dev libxdo-dev libayatana-appindicator3-dev librsvg2-dev patchelf xdg-utils fonts-noto-cjk
cd desktop
npm ci

# 连接本机 Java 服务，开发和打包分别执行
npm run tauri:dev:local
npm run tauri:build:local

# 连接远程服务，首次使用先编辑 .env.server 中的 VITE_API_BASE_URL
cp -n .env.server.example .env.server
npm run tauri:dev:server
npm run tauri:build:server
```

选择一种服务模式打包即可。两个模式使用相同包名和版本，后一次构建会覆盖前一次的安装包。安装包不含 Java 后端。

```bash
# 在 desktop/ 下安装，之后从应用菜单打开「家庭管理」
sudo apt install ./src-tauri/target/release/bundle/deb/*.deb
```

也可在工作流进入默认分支后，从 GitHub Actions 手动运行「Ubuntu 桌面版」。选择 `server` 时需先设置仓库变量 `VITE_API_BASE_URL`。运行成功后从该次运行的 Artifacts 下载安装包压缩文件。

工作流会执行前端和 Rust 测试，在隔离的回收站中检查照片和文件夹内容，安装生成的 `.deb`，并在虚拟显示器中启动应用、检查登录页渲染和保存截图。浏览器测试使用模拟服务和模拟照片索引，在 WebKit 和 Chromium 中检查登录、概览、照片目录、会话恢复和退出，并对比两种窗口尺寸下的关键区域。

本地可在 `desktop/` 下用以下命令复跑浏览器测试（需要 Python 和 uv）。

```bash
npm run build -- --mode local-service
uv run --no-project --with playwright==1.66.1 playwright install webkit chromium
uv run --no-project --with playwright==1.66.1 python src/test/desktop_smoke.py dist
```

实机验收还需检查真实服务登录、中文字体、文件定位、回收站恢复、PDF 预览和系统默认播放器。挂载点不支持回收站时应报错并保留原文件。

## Hermes 微信对话接入

独立的家庭管理 MCP 服务位于 [`mcp-server/`](mcp-server/README.md)，提供对话记账、查账、支出删除、任务管理、课程表与上课/请假记录、随身记增删改查，以及只读存折查询（不可新增、编辑、删除存折）。通过现有后端 API 操作数据，账号固定家庭；仅限授权私聊。配置、安装、验证和防重边界见该目录说明。

## 本地启动

1. 在 `deploy/` 目录复制 `.env.example` 为 `.env`，修改三个数据库密码。
2. 启动数据库：`docker compose -f deploy/compose.yml up -d mysql`。
3. 启动后端：进入 `server/`，执行 `mvn spring-boot:run`。
4. 启动前端：进入 `web/`，执行 `npm install` 和 `npm run dev`。
5. 浏览器访问 `http://localhost:5173`。

首次启动会在不存在超级管理员时创建初始账号：

- 账号：`admin`
- 密码：`family-admin-123`

正式部署前必须通过 `BOOTSTRAP_ADMIN_USERNAME`、`BOOTSTRAP_ADMIN_PASSWORD` 修改初始凭据，并设置足够长的 `JWT_SECRET`。创建首个管理员后，可关闭 `BOOTSTRAP_ADMIN_ENABLED`。

## 一键容器启动

配置 `deploy/.env` 后执行：

```shell
docker compose -f deploy/compose.yml up -d --build
```

访问 `http://localhost:8088`。图片文件保存在仓库的 `storage/` 目录，数据库使用 Docker 卷持久化。

## 验证

```shell
cd server
mvn test
mvn -DskipTests package

cd ../web
npm run typecheck
npm test -- --run
npm run build

cd ../desktop
npm run lint
npm run typecheck
npm run test
npm run build

cd src-tauri
cargo fmt -- --check
cargo clippy --all-targets --all-features -- -D warnings
cargo test
```
