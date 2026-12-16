# 番茄钟（Pomodoro）

原生 macOS 菜单栏番茄钟：常驻菜单栏，到点用系统通知和提示音提醒。使用 Swift + SwiftUI + AppKit 编写，无第三方依赖，不联网。

| 计时面板 | 设置 |
| :---: | :---: |
| ![计时面板](docs/screenshots/timer.png) | ![设置](docs/screenshots/settings.png) |

## 功能

- **经典番茄节奏**：专注 25 分钟 → 短休息 5 分钟；每完成 4 个番茄进入 15 分钟长休息（间隔可调 2–8）。
- **菜单栏常驻**：空闲时显示番茄图标，计时中 / 暂停时显示实时倒计时（如 `24:59`），不占用 Dock。
- **到点提醒**：系统通知 + 提示音（清脆 / 柔和 / 明亮 / 静音）。如果通知权限被关闭，会自动退化为应用内弹窗提醒，提醒不会无声丢失；点击系统通知可直接打开面板。
- **菜单栏被折叠也不怕**：菜单栏很挤导致图标被 macOS 收进折叠区时，点击通知，或者在 Finder / 启动台里再次打开「番茄钟」，会在屏幕顶部居中显示同样内容的面板。
- **灵活配置**：专注 1–90 分钟、短休息 1–60 分钟、长休息 1–120 分钟；可分别设置「专注结束自动开始休息」「休息结束自动开始专注」（默认只自动开始休息）。
- **今日统计**：完成的番茄数与专注时长按本地日期累计并保存在本机。
- **原生体验**：左键打开面板，右键菜单快捷操作（开始 / 暂停、跳到下一阶段、退出）；深浅色外观自适应；设置自动保存。
- **隐私**：无网络请求、无第三方 SDK，数据仅保存在本机 `UserDefaults`。

## 系统要求

- macOS 13 Ventura 或更高版本。
- 构建需要 Swift 5.9+；Command Line Tools 即可，不要求完整 Xcode。已在 macOS 27 + Swift 6.4 Command Line Tools 环境验证。

## 安装与运行

推荐用安装脚本：编译 release、组装 `dist/番茄钟.app`、复制到 `/Applications/番茄钟.app` 并启动。

```bash
./scripts/install.sh
```

- 想装到其他目录：`POMODORO_INSTALL_DIR=~/Applications ./scripts/install.sh`
- 只构建不安装：`./scripts/build-app.sh`，产物在 `dist/番茄钟.app`，可直接 `open dist/番茄钟.app`。
- 卸载：退出应用后删除 `/Applications/番茄钟.app`，需要的话再执行 `defaults delete com.desolateyh.pomodoro` 清除设置与统计。

苹果菜单栏应用需要本机签名；构建脚本使用 ad-hoc 签名（`codesign --sign -`），足够本机自用。如果要分发给其他 Mac，需要换成 Apple Developer ID 签名并公证。

## 使用说明

- 首次启动会自动弹出面板（没有 Dock 图标，避免找不到入口）；之后点击菜单栏图标打开或收起面板。面板收起后，在 Finder / 启动台再次打开应用也会重新弹出面板。
- 点击「开始专注」开始计时；首次开始计时时系统会询问通知权限。即使不允许通知，到点仍会弹窗提醒。
- 菜单栏图标：待机时是番茄图标，计时中 / 暂停时显示倒计时数字。悬停可看到当前阶段、剩余时间和状态。
- 右键点击菜单栏图标：打开番茄钟 / 开始或暂停 / 跳到下一阶段 / 退出番茄钟。
- 面板右上角齿轮进入设置；设置页底部有「退出应用」。面板打开时也可以按 `⌘Q` 退出。
- 收起面板不会停止计时；退出应用会停止计时（进行中的计时不会跨启动恢复）。
- 修改时长会立即应用到尚未开始的计时；进行中或已暂停的番茄继续沿用开始时的时长。
- 「跳过」不计入统计，也不触发提醒；跳过或完成长休息会开启新一轮。
- 设置 → 提醒里可以试听提示音、发送测试提醒，以及查看系统通知权限状态。

### 小提示

- 如果菜单栏很拥挤（刘海屏、前台应用菜单很长或打开了很多菜单栏图标），macOS 可能把图标收进 « 折叠区；点击 « 即可看到被收起的「番茄钟」。应用本身已经尽量做窄：空闲时只显示小番茄图标（约 34 pt），计时时只显示倒计时（约 51 pt）。此时点击通知或从 Finder / 启动台再次打开应用，仍会弹出面板。
- 桌面浮动面板：点击面板外部或按 `Esc` 即可收起，也可以拖动它。
- 设置项和今日统计保存在 `~/Library/Preferences/com.desolateyh.pomodoro.plist`。
- 提示音使用系统自带声音（`/System/Library/Sounds`），静音时仍然会发通知。

## 开发

```text
Sources/PomodoroCore/        纯逻辑：状态机、设置、统计、提醒文案（可独立测试）
Sources/Pomodoro/            AppKit + SwiftUI：菜单栏、面板、设置、通知、声音
Tests/PomodoroCoreChecks/    无第三方依赖的测试运行器
scripts/                     测试、构建、安装、应用图标生成
Support/Info.plist           App 元数据（LSUIElement = 菜单栏应用）
```

### 运行核心检查

```bash
./scripts/test.sh
```

当前环境只有 Command Line Tools，不带 XCTest，也没有 Swift Testing 的宏插件，所以核心逻辑由仓库内的轻量检查器 `PomodoroCoreChecks` 驱动（`swift run PomodoroCoreChecks`，共 51 项检查）。装有完整 Xcode 的环境可以很自然地迁移到 XCTest。

### 构建

```bash
./scripts/build-app.sh
```

- 应用图标在构建时由 `scripts/make-icon.swift` 用 AppKit 绘制成 `.iconset` 再交给 `iconutil`，仓库不存放二进制图片。
- 构建产物是 `dist/番茄钟.app`（arm64），Bundle ID 为 `com.desolateyh.pomodoro`。

### 设计要点

- `PomodoroEngine` 不持有定时器：所有方法接收 `Date`，运行时保存绝对截止时间，因此不会因为定时器精度或系统休眠而走慢；休眠唤醒后会按实际经过的时间补算并只触发一次完成。
- 每次到点返回一个 `SessionCompletion`；`AppModel` 负责加统计、播放提示音和投递通知，核心状态机不依赖 AppKit。
- 自动开始策略存在于引擎里：专注结束默认自动开始休息，休息结束默认停下等待用户开始下一个番茄。
- 通知文案集中在 `PomodoroReminder`；系统通知不可用或被拒绝时由 `NotificationManager` 退回到 `NSAlert`。
- 菜单栏状态项与面板由 `StatusBarController` 管理（`NSStatusItem` + `NSPopover`），设置和计时界面是 SwiftUI，二者共享同一个 `AppModel`。
