# 来源与声明 / NOTICE

本仓库是 **Freefall 的非官方简体中文社区版**（macOS），不是官方发行版，也未获得上游作者
[walidboulanouar](https://github.com/walidboulanouar) 的隶属、赞助或背书。

- 上游项目：<https://github.com/walidboulanouar/freefall>
- 上游许可证：MIT（见本仓库 `LICENSE`，版权归上游作者）
- 汉化同步基线：上游标签 `v0.4.0`（提交 `e2644207c196d70f737a4a4260e30a34baefe470`）
- 社区维护者：[@pengyezahuopu](https://github.com/pengyezahuopu)
- 仓库：<https://github.com/pengyezahuopu/freefall-zh-cn>

## 本仓库的改动范围

1. 新增 `app/Sources/FreefallCore/Localized.swift`（运行时按英文原句查表、`%@` 句式匹配、漏翻日志）。
2. 在 `app/Sources/FreefallApp/`、`app/Sources/FreefallClient/UI/` 的**显示处**给动态字符串加 `L()`；参与逻辑比较的值保持英文。
3. 新增 `app/Resources/zh-Hans.lproj/`（`Localizable.strings`、`InfoPlist.strings`），并在 `Freefall-Info.plist` 声明 `CFBundleLocalizations`；`app/scripts/bundle.sh` 打包时复制语言资源。
4. 新增 `app/scripts/l10n-zh-Hans/` 翻译工程（译文分片、生成校验、漏翻审计、回归样本）与 `scripts/update-zh.sh`、`scripts/install-release.sh`、GitHub Actions 工作流。
5. `README.md` 顶部增加指向本中文说明的提示；`README.zh-CN.md`、`NOTICE.md`、`docs/images/zh-Hans/` 为本仓库新增。

未改动上游的安全策略、确认规则、隐私默认值与模型调用协议。

## 第三方翻译与设计致谢（均为 MIT）

- **ccBilly-aipm/freefall-zh-hans**（<https://github.com/ccBilly-aipm/freefall-zh-hans>）：`Localized.swift` 运行时方案、`app/scripts/l10n-zh-Hans/` 工具链与约 800 条 v0.3.0 译文分片（`parts/`）。本仓库在其许可下复用并针对 v0.4.0 修订、补充译文与测试。
- **yadang1130/freefall-zh-cn**（<https://github.com/yadang1130/freefall-zh-cn>）：更新脚本的合并预演、校验、备份与安全替换流程设计参考。
- **CB257526/freefall-zh-cn**（<https://github.com/CB257526/freefall-zh-cn>）：版本严格匹配、备份还原、调用方零编译的思路参考。

以上项目均为独立第三方，与上游及本仓库之间不存在隶属或背书关系。

## 安全与隐私

- 本仓库不收集遥测，安装/更新脚本不联网上传任何用户数据（下载发布物与依赖除外）。
- 预编译包在 GitHub Actions 中由本仓库源码构建，发布时附带 `SHA256SUMS`；请只从本仓库 Releases 下载并核对校验值。
- 汉化只改界面文案；数据流向、模型与密钥仍完全由上游 Freefall 和你自己的配置决定。
- 发现译文问题或安全问题，请在本仓库开 Issue（安全问题请用 GitHub 私密漏洞报告）；若问题源自上游代码，请同时反馈上游。
