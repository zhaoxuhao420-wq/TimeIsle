<div align="center">
  <img src="clock.png" width="131" alt="TimeIsle with a live analog dial and digital clock">
  <h1>TimeIsle · 时岛</h1>
  <p>A small offline clock, countdown, stopwatch and alarm for macOS.</p>
  <p><a href="https://github.com/zhaoxuhao420-wq/TimeIsle/releases/latest">Releases</a> · <a href="../README.md">简体中文</a> · <a href="https://github.com/zhaoxuhao420-wq/TimeIsle/issues/new/choose">Report an issue</a></p>
</div>

I wanted to start a timer without leaving the window I was working in. Click the clock below the menu bar, start a countdown, then click back into your work. The remaining time stays visible at the top of the screen.

<p align="center">
  <img src="timer.png" width="46%" alt="Countdown with preset durations">
  <img src="stopwatch.png" width="46%" alt="Stopwatch with pause and reset controls">
</p>

## Install

[Download the Apple silicon build](https://github.com/zhaoxuhao420-wq/TimeIsle/releases/download/v1.1.0/TimeIsle-1.1.0-macOS-arm64.zip) for macOS 13 or later. The [release page](https://github.com/zhaoxuhao420-wq/TimeIsle/releases/tag/v1.1.0) includes the SHA-256 checksum. The interface is in **Simplified Chinese**. Intel Macs have not been tested.

Unzip the archive, drag **时岛.app** to Applications and open it. Look just below the menu bar. There is no Dock icon. To start it at login, add the app to Login Items in System Settings.

The download is ad hoc signed and has not been notarized by Apple. macOS may block it. You can also [build it locally](#build-from-source).

## A quick guide to the controls

| Label | What it does |
| --- | --- |
| 倒计时 | Countdown. Pick a preset or click the digits and type. Use Tab to move between fields. |
| 秒表 | Stopwatch. Press Space or Return to start or pause. |
| 闹钟 / 每天重复 | Alarm / repeat daily. Set one alarm at a time. |
| 静音 / 有声 | Silent visual alert / sound. The countdown and alarm share this setting. |
| 预览提醒 | Preview the alert in settings. The gear also opens the color and symbol choices. |
| 5 分钟后提醒 | Snooze for five minutes. |
| 退出时岛 | Quit. Right-click the clock to find this command or move the clock to another display. |

<p align="center">
  <img src="prefs.png" width="46%" alt="Color, sound and symbol preferences">
  <img src="alert.png" width="46%" alt="Alarm with five-minute snooze and dismiss buttons">
</p>

**Keep TimeIsle running for alerts.** It cannot wake a sleeping Mac. It checks for missed alerts when the Mac wakes up.

The clock and hands use macOS local time. Elapsed intervals use a separate continuous clock so that adjusting the system clock does not jump a running countdown. TimeIsle makes no network requests and stores preferences locally.

## Build from source

Install Xcode or the Apple Command Line Tools (`xcode-select --install`). Quit any running copy before opening your build.

```sh
git clone https://github.com/zhaoxuhao420-wq/TimeIsle.git
cd TimeIsle
./build.sh
open "build/时岛.app"
```

The build uses Objective-C and AppKit with no third-party libraries. Run `./build.sh test` in a logged-in macOS desktop session to exercise the app. [Issues](https://github.com/zhaoxuhao420-wq/TimeIsle/issues) and pull requests in English or Chinese are welcome.

[Contributing](../CONTRIBUTING.md) · [MIT license](../LICENSE)
