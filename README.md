# 倒计时小助手

> 把期待，数成每一天。

一个只在本机运行的 macOS 14 菜单栏倒计时应用。用 SwiftUI 与 AppKit 编写，不需要账号、不联网、不上传数据。

<p align="center">
  <img src="docs/icon.png" alt="倒计时小助手图标" width="128">
</p>

[![CI](https://github.com/bingwenwen05-lab/countdown-assistant/actions/workflows/ci.yml/badge.svg)](https://github.com/bingwenwen05-lab/countdown-assistant/actions/workflows/ci.yml)
![macOS](https://img.shields.io/badge/macOS-14.0%2B-111111?logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-2ea44f)

![倒计时小助手界面截图](docs/screenshot.png)

<p align="center">
  <sub>实际运行截图：由 GitHub Actions 在 macOS 上启动应用后截取，演示数据由 <code>scripts/make_demo_data.py</code> 生成。</sub>
</p>

<details>
<summary>查看空状态界面</summary>

<br>

![倒计时小助手空状态](docs/screenshot-empty.png)

</details>

## 功能

- **菜单栏实时倒计时**：菜单栏直接显示最近一个倒计时的名称与剩余时间，每秒更新；鼠标悬停可看到完整名称。
- **多个倒计时**：添加、编辑、删除任意数量的纪念日、旅行、考试、生日或假期；支持 8 个精选图标、备注和快捷时间（1 小时后 / 明天此时 / 一周后）。
- **大数字主卡片**：选中的倒计时会显示天、时、分、秒与时间进度；到达目标时间后自动显示“已到达”与已过去的时间。
- **系统本地提醒**：每个倒计时可选择“到点时 / 提前 10 分钟 / 提前 1 小时 / 提前 1 天”提醒，由 macOS 通知中心发送。
- **完全本地**：数据以 JSON 保存在 `~/Library/Application Support/CountdownAssistant/countdowns.json`，无网络请求、无统计、无账户。
- **原生体验**：没有 Dock 图标和常规窗口，点击菜单栏沙漏即可打开面板；支持浅色 / 深色外观。

## 安装与使用

### 下载安装（推荐）

1. 前往 [Releases](https://github.com/bingwenwen05-lab/countdown-assistant/releases/latest) 下载 `CountdownAssistant-macOS.zip`（可选下载 `.sha256` 校验文件）。
2. 解压后把 `CountdownAssistant.app` 拖进“应用程序”文件夹。
3. 首次打开：在 Finder 中**右键点击 App → 打开 → 打开**。

> 为什么需要右键打开？当前发布包使用 ad-hoc 签名，**没有 Apple Developer ID，也没有经过公证**，所以直接双击会被 Gatekeeper 拦截。如果你信任本仓库的源码，也可以执行：
>
> ```bash
> xattr -dr com.apple.quarantine /Applications/CountdownAssistant.app
> ```
>
> 之后就可以正常双击启动。

### 开始使用

1. 启动后，菜单栏会出现一个沙漏图标，并自动弹出面板。
2. 点击 **新建**，填写名称、选择图标与目标时间，按需开启提醒，然后保存。
3. 首次保存带提醒的倒计时时，macOS 会询问通知权限；请选择“允许”。
4. 之后点击菜单栏的沙漏即可随时查看；在列表中点击某一项可切换主卡片，点击行尾的 `…` 可编辑或删除。
5. 退出：点击面板右上角的 `…` → “退出倒计时小助手”，或按 `⌘Q`。

> 如果误点了“不允许”，倒计时仍可正常使用，但不会收到提醒。可到 **系统设置 → 通知 → 倒计时小助手** 中重新开启。

### 系统要求

- **macOS 14 Sonoma 或更高版本**（应用部署目标为 macOS 14.0）。
- 通用架构：同时支持 Apple Silicon 与 Intel Mac。
- 下载包约 1.1 MB；无第三方运行时依赖。

### 提醒规则说明

- 提醒由 macOS 本地通知中心调度，到点时会显示横幅并播放提示音。
- 设置“提前 N 分钟”时，如果对应的提醒时间已经过去，该条提醒会被跳过，不会补发。
- 电脑关机期间不会发送提醒；重新开机后，已到期的提醒不会补发。
- 应用不会自动设置为登录项，也不会请求开机自启权限。如需开机运行，请到 **系统设置 → 通用 → 登录项** 中手动添加。

## 从源码运行

需要 macOS 14+、Xcode 15+（或带 Swift 5.9+ 与 macOS 14+ SDK 的 Command Line Tools）。

```bash
git clone https://github.com/bingwenwen05-lab/countdown-assistant.git
cd countdown-assistant

# 运行单元测试
make test

# 构建通用架构的 dist/CountdownAssistant.app
make app

# 启动应用
make run

# 可选：打包成 zip（artifacts/CountdownAssistant-macOS.zip）
make zip
```

`make app` 实际执行 `scripts/build-app.sh`：使用 Swift Package Manager 编译通用二进制（`arm64` + `x86_64`），组装 `.app` 目录，复制 `Info.plist` 和图标，最后做 ad-hoc 签名。`make verify` 会进一步校验架构、部署目标、图标与签名。

### 开发目录

```text
.
├── Package.swift                     # Swift Package 配置
├── Sources/
│   ├── CountdownCore/                # 纯逻辑库：模型、倒计时计算、校验、提醒计划、存储
│   └── CountdownAssistant/           # macOS 应用：菜单栏、弹出面板、SwiftUI 界面、通知调度
├── Tests/CountdownCoreTests/         # XCTest 单元测试
├── Resources/
│   ├── Info.plist                    # LSUIElement、最低系统版本等
│   └── AppIcon.icns                  # 应用图标
├── scripts/
│   ├── build-app.sh                  # 构建并组装 .app
│   ├── verify-app.sh                 # 校验 .app
│   ├── make_icon.py                  # 可复现地生成图标（开发用）
│   └── make_demo_data.py             # 生成演示数据（CI 截图 / 开发用）
├── .github/workflows/ci.yml          # 测试、构建、启动冒烟与 Release 工作流
├── Makefile
└── docs/
    ├── icon.png
    ├── screenshot.png                # 有数据时的真实运行截图
    └── screenshot-empty.png          # 空状态真实运行截图
```

### 架构简介

- `CountdownCore` 不依赖 AppKit / SwiftUI，负责：
  - `CountdownEvent` / `CountdownDraft` 与输入校验；
  - `CountdownMath`：剩余时间、已过去时间、进度；
  - `CountdownOrdering` / `CountdownMenuBar`：排序与菜单栏文案；
  - `NotificationPlanner`：把倒计时与提醒提前量转换为可调度的通知计划；
  - `CountdownStore`：JSON 文件读写、校验、增删改与通知重排，数据文件损坏时自动备份。
- `CountdownAssistant` 是薄的原生外壳：
  - `AppDelegate` 管理 `NSStatusItem`、`NSPopover` 和每秒刷新的菜单栏标题；
  - `NotificationManager` 通过 `UserNotifications` 请求授权并调度本地通知；
  - SwiftUI 视图负责面板、主卡片、列表与编辑表单。

### 测试与 CI

当前共 32 项 XCTest 单元测试，覆盖倒计时边界（不足一秒向上取整、恰好到点、已过期）、格式化、排序、菜单栏文案与截断、输入校验、提醒去重/过滤/跳过过期时间、JSON 持久化、数据损坏备份与保存失败处理。

CI 工作流在 GitHub Actions 的 **`macos-15`** runner 上执行：

1. `swift test`（32 项测试）；
2. `bash scripts/build-app.sh` 构建通用 `.app`；
3. `bash scripts/verify-app.sh` 校验架构、部署目标（`minos 14.0`）、`LSUIElement`、图标与签名；
4. 启动 `.app` 做进程存活冒烟测试：第一次启动检查空状态；第二次启动前在临时 runner 上写入演示数据，检查有数据时的主卡片与列表，并截取两张真实界面图；
5. 上传 `CountdownAssistant-macOS.zip`、`.sha256` 校验文件与两张截图。

当推送 `v*` 标签时，会创建对应的 GitHub Release 并附加 zip 包。

> **关于 macOS 14 的兼容性说明**
>
> GitHub 已于 2026-11-02 退役 `macos-14` 托管 runner。本项目把最低系统版本固定为 **macOS 14.0**，所有用到的 API 都在 macOS 14 可用；当前构建与测试在 GitHub Actions 的 `macos-15`（macOS 15.8、Xcode 16.4）上完成，`verify-app.sh` 还会从 Mach-O load command 确认 `arm64` 与 `x86_64` 两个切片的 `minos` 都是 14.0。  
> 但自动化流程**无法替代在真实 macOS 14 设备上的运行验证**。如果你在 macOS 14 上遇到问题，请提交 Issue 并附上系统版本与复现步骤。

### 重新生成图标（可选）

提交的图标已随仓库提供，一般不需要重新生成。修改 `scripts/make_icon.py` 后，在具有 Python 3、Pillow 与 numpy 的环境中执行：

```bash
make icon
```

会更新 `Resources/AppIcon.icns` 与 `docs/icon.png`。

### 生成演示数据（可选）

`scripts/make_demo_data.py` 默认把演示 JSON 输出到标准输出；只有显式传入 `--output` 时才会写文件，因此不会自动改动真实数据：

```bash
python3 scripts/make_demo_data.py --output /tmp/countdowns-demo.json
```

CI 用它为第二次启动截图准备一次性演示数据。

## 数据与隐私

- 所有倒计时数据保存在本机：`~/Library/Application Support/CountdownAssistant/countdowns.json`。
- 应用不包含网络代码，不收集任何信息，也不需要登录。
- 如果数据文件无法解析，应用会先把原文件备份为同目录下的 `countdowns.corrupt-<时间戳>-<随机后缀>.json`，并以空列表启动，避免无提示地覆盖原数据。
- 卸载：退出应用后删除 `CountdownAssistant.app` 及上述数据目录即可。

## 已知限制

- 发布包没有 Apple Developer ID 签名，未经过公证，需要右键打开（见上文）。
- 仅提供简体中文界面；时间显示使用当前系统时区。
- 不支持 iCloud 同步、重复 / 循环倒计时、自定义提醒提前量、自定义图标或表情。
- 提醒依赖 macOS 通知中心；关闭通知权限或在关机期间到点不会补发提醒。
- 不会自动随系统启动，需要手动加入登录项。

## 许可证

[MIT](LICENSE) © 2026 bingwenwen05-lab
