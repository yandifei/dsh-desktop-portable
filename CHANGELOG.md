# 变更日志

本项目的所有重要变更都记录在这里。

## v0.4.0-rc.2（2027-01-01）

基于上游 `0.4.0-rc.2` payload 自动打包发布。

- payload：`0.4.0-rc.2`，构建时校验 Authenticode 签名与 feed 公布的 SHA-512；内置 Node 升至 `24.22.3`，默认更新通道改为 `stable`。
- 相对 `0.2.2-rc.5` 的量级变化：`app.asar` 约 199.4 MB → 236.9 MB，packed 条目 21,722 → 23,579，`node_modules` 包 587 → 653（新增 85、移除 19），Release zip 396.0 MB → 412.8 MB。
- 上游新增特性（摘要）：会话全文搜索、辅助模型配置、多目录工作区、可选 SQLite 会话存储/搜索后端、CUA/SSH 执行主机/设备目录/朗读语音等；详见 [docs/v0.4.0-audit.md](docs/v0.4.0-audit.md)。
- 补丁适配：Host 环境锚点同时兼容 0.2.x 的 `this.environment` 与 0.4.x 的局部 `environment`；工作区、协议与 `defaultDshHome()` 锚点未变；21,820 个未改动文件逐字节一致，asar 清单自检通过。
- 路径加固：主进程新增显式 `app.setPath("temp", <exe>\@deepseek-aidsh-desktop-updater\temp)` 与 `app.setPath("downloads", <exe>\downloads)`，与 `userData`/`sessionData` 重定向一起覆盖 `app.getPath` 的所有可写目录。
- 官方路径审计：新增的会话搜索索引在 `.dsh\cache\session-search\`，可选 SQLite 数据库在会话存储根目录；CUA 动画着色器缓存走 `LOCALAPPDATA` 重定向；SSH 守护进程在远端 `~/.cache/dsh/`；0.4.0 未新增注册表写入（协议注册仍默认禁用，其余注册表访问均为只读）。边界与 WSL 例外见审计文档。
- CI/CD：新增每小时检查官方 feed 的 `release-portable` 流水线（构建、校验、启动自检、发布 latest Release、失败自动开 issue）与推送/PR 的 `ci` 补丁锚点检查；版本文档自动更新。

## v0.2.2-rc.5（2026-11-19）

基于上游 `0.2.2-rc.5` payload 重新打包（官方 feed 已推进到该版本，发布日期 2026-11-18）。

- payload：`0.2.2-rc.5`。feed 同时提供 SHA-512，构建时校验 SHA-512 与 Authenticode 签名。
- 补丁锚点未变：`lib/main.js` 与两个 workspace-controller 模块均匹配；20053 个未改动文件逐字节一致。
- 便携补丁面、数据布局、更新逻辑与 rc.2 相同，无新增改动。
- 产物：`DSH-Desktop-Portable-0.2.2-rc.5-win-x64.zip` 与同名 `.sha256`。

## v0.2.2-rc.2（2026-11-13）

基于上游 `0.2.2-rc.2` payload 重新打包（上游 GitHub 发版 `dsh-v0.2.2-rc.2`，2026-11-11）。

- payload：`0.2.2-rc.2`。打包时官方桌面 feed（`nightly.yml`）仍指向 `0.2.2-rc.1`，因此按版本号固定构建，
  只能校验安装包的 Authenticode 签名（feed 没有为该版本发布 SHA-512）。
- 补丁锚点在 rc.2 的 payload 上未变，便携补丁面与 rc.1 完全一致。
- 便携更新器：版本改为比较大小而不是字符串相等。当前包比 feed 新时保持不动、不再降级，
  同时正确处理预发布序号（`-rc.2` > `-rc.1`）。
- 打包：解包后删除 NSIS 的 `$PLUGINSDIR` 暂存目录（约 285 MB，内含 payload 的另一份副本），不再打进 zip。
  构建脚本与更新器都已处理，更新时也不会把这些文件拷进包目录。
- 发布流程：`v*` 标签决定构建哪个 payload 版本（此前所有标签都取 feed 的 `latest`，打固定版本标签会发错包），
  Release 正文会写明确切版本。
- 发布标记：以 **latest** 发布而非预发布，保证 `/releases/latest` 与 Releases 页始终指向最新可下载的包。
  GitHub 的 "latest" 与 "pre-release" 互斥，因此 rc 构建不再带预发布标记——版本号本身仍是 `rc`。
- **修复 rc.2 发布包无法启动**：`Patch-Asar.js` 计算数据区起点时用了 `16 + jsonLength`，忽略了 header 的
  4 字节对齐填充。当 header 长度不是 4 的倍数时（rc.2 的 padding 为 3），读文件会整体前移 3 字节：
  根 `package.json` 变成 `);{…}` 的非法 JSON，Electron 回退到默认页；完整性块因为也是按同一份错位数据
  重算的，所以「校验全过」但内容已坏。rc.1 的 header 恰好对齐，所以没暴露。
  现在改为按文件头里的 `headerSize` 计算数据区起点（`8 + headerSize`），并在写完归档后自检：
  根 `package.json` 必须能 `JSON.parse`、三处补丁标记必须存在、**所有未改动文件必须与原包逐字节一致**；
  任一项不通过就删除临时归档、保持原 payload 不动（退出码 2）。
  `verify-release.ps1` 增加同样的断言，这类事故以后在发布前就会被拦下。

## v0.2.2-rc.1（2026-11-11）

首次公开发布。

- 基于官方 DeepSeek Harness 安装包构建 Windows x64 便携包的工具链。
- 只补丁 `resources/app.asar`：
  - `DSH_HOME`、Electron `userData`/`sessionData`、临时目录与壁纸引擎数据目录都落在 exe 同级；
  - `defaultDshHome()` 解析到 exe 同级；
  - Host 进程的 `USERPROFILE`/`LOCALAPPDATA` 指向便携的 `home` 目录；
  - 首次工作区落在 `.dsh\workspace`；
  - `dsh://` 协议注册改为可选（`DSH_DESKTOP_REGISTER_PROTOCOL=1`）；
  - 禁用官方 NSIS 自动更新（`app-update.yml` 改名）。
- 便携更新器（`Update-Harness.ps1`）：下载官方安装包、校验 SHA-512 与 Authenticode、解包但不运行、
  重新打补丁并保留用户数据。
- GitHub Actions 工作流：标签发布 + 每周的上游兼容性检查。
- 解包支持 NSIS 内层的 `$PLUGINSDIR/app-64.7z`，只装了 7-Zip 的机器在构建脚本和更新器里都能用。
- `Verify-Release.ps1`（校验和、必需文件、个人数据检查）、中文 README、贡献指南、Issue/PR 模板与排障文档。
