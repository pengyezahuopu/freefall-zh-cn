# Freefall 简体中文社区版（macOS）

[English](README.md) · 上游：[walidboulanouar/freefall](https://github.com/walidboulanouar/freefall)

**这是 Freefall 的非官方简体中文汉化分支**，基于官方 **v0.4.0**。界面、首次引导、设置、权限说明、隐私告知和主要提示均为简体中文；功能、安全策略与上游一致，只改显示文案。

> 本项目与上游作者没有隶属、赞助或背书关系。“Freefall”名称与图标归上游作者所有，沿用仅为说明基于哪个项目。

| 主面板 | “会发送什么，发给谁” |
| --- | --- |
| ![主面板](docs/images/zh-Hans/popover.png) | ![首次运行告知](docs/images/zh-Hans/onboarding-share.png) |
| 模型设置 | 权限页 |
| ![设置](docs/images/zh-Hans/settings-models.png) | ![权限](docs/images/zh-Hans/onboarding-permissions.png) |

## 做了什么

- **按英文原文查表**：`app/Resources/zh-Hans.lproj/Localizable.strings` 以英文原句为键；系统语言是简体中文时整包生效，其他语言回退英文。
- **只改显示**：参与逻辑判断的字符串（模式值、状态码、同意名单里的公司名）不翻译；模型回复、任务标题、命令行保持原文。
- **v0.4.0 适配**：补全了 v0.4.0 改写的隐私告知与“文字和控件…即使被其他窗口遮挡”句式、模型说明行、权限页 macOS 27 新名称与步骤、首次任务卡片、操控模式说明、隐藏密码管理工具等新增文案。
- **可校验**：译文分片 → 生成表（占位符/格式校验）、源码漏翻审计、121 句运行时回归样本、`FREEFALL_L10N_LOG` 运行时漏翻日志。
- **可更新**：跟随上游 `v0.4.0`；`./scripts/update-zh.sh --merge-upstream` 预演合并官方代码，冲突时不动工作区。
- **不改上游安全行为**：除 `app/Sources/FreefallApp/DriveStepView.swift` 等显示处加 `L()` 外，未改动安全闸门、确认规则与执行逻辑。

## 安装

### 方式一：下载预编译包（推荐普通用户）

要求 macOS 14+、Apple 芯片（M 系列）。

```sh
curl -fsSL https://raw.githubusercontent.com/pengyezahuopu/freefall-zh-cn/main/scripts/install-release.sh | sh
```

脚本会从本仓库 Releases 下载 DMG、校验 `SHA256SUMS`，先备份现有 `/Applications/Freefall.app` 到 `~/Library/Application Support/Freefall/ChineseBackups/`，再安装并打开。也可以到 [Releases](../../releases) 手动下载 `Freefall-*-zh.*-macOS-arm64.dmg` 和 `SHA256SUMS` 自行校验、拖入“应用程序”。

- 预编译包为 ad-hoc 签名（无 Apple 公证），首次打开若被 Gatekeeper 拦下，请到“系统设置 → 隐私与安全性”点“仍要打开”。
- 安装前会请求 Freefall 退出；备份保留在 `ChineseBackups/`，可随时手动放回。

### 方式二：从源码构建（推荐开发者）

需要：macOS 14+、Apple 芯片、Xcode 命令行工具（Swift 6）、Python 3.11+ 或 [uv](https://docs.astral.sh/uv/)。

```sh
git clone https://github.com/pengyezahuopu/freefall-zh-cn.git
cd freefall-zh-cn
./scripts/update-zh.sh --local
```

`--local` 会：校验译文与回归样本 → `make app`（用本机稳定签名身份，重建后系统权限不丢）→ 校验 bundle id/签名/资源 → 请求退出旧 Freefall → 备份 → 替换 `/Applications/Freefall.app` 并打开。

只检查或只构建：

```sh
./scripts/update-zh.sh --check        # 只做译文表/漏翻/回归校验
./scripts/update-zh.sh --no-install   # 拉取更新并构建，不替换应用
./scripts/update-zh.sh --restore      # 用最近一次备份还原 /Applications/Freefall.app
```

## 更新与跟进上游

```sh
git pull                             # 跟进本仓库的汉化更新
./scripts/update-zh.sh --merge-upstream   # 合并官方 upstream/main（先预演，冲突则停）
```

合并上游后若出现新的英文文案：`python3 app/scripts/l10n-zh-Hans/audit.py .` 会列出漏翻，补到 `app/scripts/l10n-zh-Hans/parts/` 对应分片后重新 `python3 app/scripts/l10n-zh-Hans/build_strings.py`，再构建安装。

> 官方应用内的“检查更新”不会覆盖中文版：本仓库不接官方更新通道。升级请用上面的脚本或重新下载本仓库 Release。

## 维护者发布（tag 与手动兜底）

- 推送形如 `v0.4.0-zh.2` 的 tag 会触发 `.github/workflows/release.yml`：macOS runner 上跑校验 → `scripts/build_dmg.sh` → 打包 `Freefall-<version>-macOS-arm64.dmg` 与 `SHA256SUMS` → 创建 Release。
- 若 Actions 的 macOS runner 排队超时或不可用，可本地兜底（产物与 CI 相同）：

```sh
scripts/build_dmg.sh
mkdir -p release && cp dist/Freefall.dmg "release/Freefall-0.4.0-zh.2-macOS-arm64.dmg"
(cd release && shasum -a 256 *.dmg > SHA256SUMS)
gh release create v0.4.0-zh.2 release/* --title "Freefall 0.4.0-zh.2 简体中文版（macOS）" --notes-file NOTES.md
```

## 首次使用提示（中文环境）

1. 引导页先点 **见它怎么工作：试试 “scroll down”**，不需要 Key 和权限；再按引导授“屏幕录制 / 辅助功能 / 麦克风”。
2. **中文语音**：设置 → 语音 → 语音识别，选 **本地** 并下载 **Whisper Small**（约 250 MB，支持中文）；Live 的云端识别不支持中文时请保持关闭。也可以在引导第 3 步选 Whisper Small。
3. **中文指令**：`scroll down`、`open Calculator` 等即时指令只认英文；整句中文请求会走模型规划（例如“向下滚动到页面底部”）。
4. **接模型**：支持 OpenAI（Responses）、Anthropic、Gemini、OpenRouter、DeepSeek、Vercel、Ollama、自定义 OpenAI 兼容接口；界面里“模型”栏可直接填模型名。
5. **数据去向**：默认会把屏幕画面、语音和当前应用文字发给你选的模型服务。涉及密码/网银/隐私窗口时关闭相关窗口、开启“隐藏密码管理工具”，或改用本地模型。

## 目录结构

```
app/Resources/zh-Hans.lproj/           生成的中文语言包（勿手改）
app/Resources/Freefall-Info.plist      声明 CFBundleLocalizations = en, zh-Hans
app/Sources/FreefallCore/Localized.swift  按英文原句查表的运行时 L()（含 %@ 句式）
app/Sources/FreefallApp/…              仅显示处包 L() 的少量改动
app/scripts/l10n-zh-Hans/parts/        译文源文件（按界面分 7 个分片 + InfoPlist.strings）
app/scripts/l10n-zh-Hans/build_strings.py  合并分片 → Localizable.strings，并校验
app/scripts/l10n-zh-Hans/audit.py      扫源码找“界面会显示但表里没有”的英文
app/scripts/l10n-zh-Hans/probe/        121 句回归样本
scripts/update-zh.sh                   校验/更新/构建/安装/还原
scripts/install-release.sh             下载并校验预编译 DMG 安装
.github/workflows/                     CI 校验与 tag 自动发布
```

## 许可证、来源与致谢

- 本项目遵循上游 **MIT** 许可证，见 [LICENSE](LICENSE)；完整声明见 [NOTICE.md](NOTICE.md)。
- 译文源文件与 `Localized.swift` 运行时方案来自非官方社区项目 [ccBilly-aipm/freefall-zh-hans](https://github.com/ccBilly-aipm/freefall-zh-hans)（MIT），在其 v0.3.0 约 800 条译文基础上适配 v0.4.0；安装/更新脚本设计参考了 [yadang1130/freefall-zh-cn](https://github.com/yadang1130/freefall-zh-cn)（MIT）与 [CB257526/freefall-zh-cn](https://github.com/CB257526/freefall-zh-cn)（MIT）的思路。
- 非官方项目，未获上游作者背书；安全问题请优先按上游 [SECURITY.md](SECURITY.md) 反馈。
