# 家庭管理安卓版

独立的 Android WebView 应用，前端资源打包在 APK 中。原 Windows 工程、业务页面、API、会话续期和后端均不修改。无需安装 Android Studio、Gradle、Rust 或 NDK。

直接引用 `desktop/src/` 的登录、收入支出、存折、每日任务、课程表、随身记、家庭管理、审计日志和账号状态。安卓专用导航、概览和样式位于本目录。照片与影片不包含在安卓版；学习笔记和试卷目前也依赖电脑本地路径，仍在 Windows 端使用。账号角色和家庭数据规则保持原有行为。

## 环境

需要 Node.js、JDK 21、Android SDK Platform 36 和 Build-Tools 36.0.0。使用 SDK 的 aapt2、D8、zipalign 和 apksigner 完成构建，不依赖 NDK。

SDK 可在 <https://developer.android.com/studio#command-line-tools-only> 下载。用其包管理工具安装上述组件，并配置 `JAVA_HOME`、`ANDROID_HOME`。构建脚本只在当前进程设置变量。

```powershell
cd desktop
npm ci
cd android
./build-apk.ps1 -SdkRoot '你的 Android SDK 目录'
```

本目录复用上一级的 Node 依赖和 `desktop/.env.server`；不要在本目录单独安装另一套依赖。服务地址必须能由手机访问，不能填写电脑 `localhost`。如果配置 HTTP，生成脚本只为该 API 主机与应用本地内容主机允许明文网络访问。应用使用后端已允许的 `http://tauri.localhost` 作为本地资源来源，页面从 APK 内加载，无需修改后端跨域配置。正式分发建议先配置 HTTPS。

## 验证与产物

```powershell
npm run typecheck
npm test
npm run build
```

新增测试集中于 `desktop/src/test/android-*.spec.ts`。

`build-apk.ps1` 生成通用架构调试签名 APK，支持 Android 7.0 及以上，可用于真机安装测试。输出位于 `build/outputs/family-admin-1.0.0-debug.apk`。签名验证由脚本自动执行，调试密钥保存在未纳入版本控制的 `.signing/debug.keystore`。正式发行需单独配置发行签名，并保留签名密钥用于后续升级。

修改服务器配置后需重新运行构建脚本，以同步网页和安卓网络配置。
