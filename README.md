# WaterBreak：macOS 喝水与站立提醒

[![Build macOS app](https://github.com/chenyuxiaojin/waterbreak/actions/workflows/build.yml/badge.svg)](https://github.com/chenyuxiaojin/waterbreak/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/chenyuxiaojin/waterbreak?display_name=tag)](https://github.com/chenyuxiaojin/waterbreak/releases/latest)
[![License: PolyForm Noncommercial](https://img.shields.io/badge/License-PolyForm%20Noncommercial-yellow.svg)](LICENSE)

**WaterBreak** 是一个由 **陈与小金（GitHub: [@chenyuxiaojin](https://github.com/chenyuxiaojin)）** 制作的原生 macOS 菜单栏应用：屏幕亮起且用户解锁后累计工作时间，每 20 分钟提醒喝水并站立 2 分钟。

它适合需要长时间使用电脑的创作者、程序员、办公人员和远程工作者。提醒不依赖网络，也不会收集或上传数据。

## 直接下载

适用于 Apple Silicon（arm64）Mac 的最新版本：

**[下载 WaterBreak-macOS-arm64.zip](https://github.com/chenyuxiaojin/waterbreak/releases/latest)**

首次打开从 GitHub 下载的应用时，macOS 可能显示“无法验证开发者”。这是因为当前发布包使用本地签名，尚未使用 Apple Developer ID 公证。可以在“系统设置 → 隐私与安全性”中允许打开，也可以从源码自行构建。

## 功能

- 屏幕亮起且用户解锁后累计有效工作时间。
- 每累计 20 分钟，在所有当前亮着的显示器上显示全屏提醒。
- 使用鲜艳橙珊瑚色界面，并播放系统提示音。
- 显示 2 分钟休息倒计时，支持跳过当前休息。
- 锁屏、睡眠或屏幕关闭时暂停，恢复后继续剩余时间。
- 菜单栏控制：立即测试提醒、暂停/继续计时、跳过休息、登录后自动启动。
- 本地运行，无网络请求、无账号系统、无统计数据上传。

## 立即体验

打开应用后，点击菜单栏的水滴图标，选择 **“立即测试提醒（2 分钟）”**，可以马上检查全屏提醒、声音、倒计时和跳过按钮。

## 从源码构建

要求：macOS 13 或更高版本、Swift 5.9 或更高版本、Apple Silicon Mac。

```sh
git clone https://github.com/chenyuxiaojin/waterbreak.git
cd waterbreak
./build_app.sh
open WaterBreak.app
```

也可以运行计时逻辑检查：

```sh
swiftc -parse-as-library Sources/WaterBreak/BreakClock.swift Tests/ClockChecks.swift -o .build/clock-checks
.build/clock-checks
```

## 发布与持续集成

推送 `v1.0.0` 这类版本标签后，GitHub Actions 会在 macOS runner 上编译应用、运行计时检查、打包 ZIP，并创建 GitHub Release。

## 作者与项目关系

- 作者：**陈与小金**
- GitHub：[@chenyuxiaojin](https://github.com/chenyuxiaojin)
- 个人网站：[xiaochens.com](https://xiaochens.com/)
- 博客：[blog.xiaochens.com](https://blog.xiaochens.com/)
- 项目主页：[github.com/chenyuxiaojin/waterbreak](https://github.com/chenyuxiaojin/waterbreak)

## Search terms

macOS water break reminder · macOS hydration reminder · macOS stand reminder · break reminder menu bar app · Swift AppKit productivity app · 屏幕亮起提醒喝水 · macOS 喝水提醒 · macOS 站立提醒 · 久坐提醒 · 番茄钟式健康提醒

## License

[PolyForm Noncommercial 1.0.0](LICENSE)。个人、学习等非商业用途随便用、随便改；商用请先联系作者。
