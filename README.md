<div align="center">
  <img src="docs/clock.png" alt="浮动时钟" width="131">
  <h1>时岛 · TimeIsle</h1>
  <p>屏幕顶部的一枚小时钟。点一下，展开倒计时、秒表和闹钟。</p>
  <p>A small offline clock, timer, stopwatch and alarm for macOS.</p>
  <p>macOS 13+ · Objective-C / AppKit · <a href="LICENSE">MIT</a></p>
</div>

<p align="center">
  <img src="docs/timer.png" alt="倒计时与常用时长" width="46%">
  <img src="docs/alarm.png" alt="设置闹钟和每天重复" width="46%">
</p>

时岛悬浮在菜单栏下方，收起时显示数字时间和同步转动的时针、分针。运行倒计时或秒表时，收起后仍能看到计时进度。应用无需网络连接，不需要账号，设置保存在本机。

## 从源码运行

需要 macOS 13 或更高版本，以及 Xcode 或 Apple Command Line Tools。缺少开发工具时可先执行 `xcode-select --install`。已在 Apple 芯片 Mac 上测试。

```sh
git clone https://github.com/zhaoxuhao420-wq/TimeIsle.git
cd TimeIsle
./build.sh
open "build/时岛.app"
```

构建脚本使用本机架构和本地临时签名，不下载第三方依赖。长期使用时，建议先退出时岛，把 `build/时岛.app` 移到「应用程序」文件夹后再打开。若希望登录后自动启动，可以在系统设置的「登录项」中添加该应用。

## 使用方法

| 操作 | 效果 |
| --- | --- |
| 点击顶部时钟 | 在倒计时、秒表、闹钟之间切换 |
| 点击时、分、秒数字 | 键盘输入数值，或用上下箭头、滚轮调整 |
| 点击有声或静音按钮 | 选择仅显示图案，或用系统铃声配合图案提醒 |
| 点击齿轮 | 自定义字体和背景颜色、选择提醒图案、预览效果 |
| 右键点击时钟 | 切换显示器、显示秒数或退出应用 |

<p align="center">
  <img src="docs/stopwatch.png" alt="秒表计时" width="46%">
  <img src="docs/prefs.png" alt="配色和提醒设置" width="46%">
</p>

一次可设置一个闹钟，支持每天重复和稍后 5 分钟提醒。倒计时和闹钟共用提醒设置。**提醒需要应用处于运行状态。** 时岛不会唤醒睡眠中的 Mac，唤醒后会检查错过的提醒。

## 计时方式

- 数字时间和小表盘读取同一份 macOS 本地时间。系统校时、切换时区或从睡眠中唤醒时，应用会重新安排刷新。
- 秒表和倒计时在运行期间使用 `mach_continuous_time` 测量时间间隔，系统时钟跳变不会直接改变计时进度。
- 应用本身不访问授时服务器。绝对时间的准确度取决于 Mac 的系统时钟。绘制延迟与屏幕实际显示延迟是两种不同的测量结果。

## 开发与验证

主程序在 [src/Island.m](src/Island.m)。请在已登录的 macOS 图形桌面中运行测试。

| 命令 | 用途 |
| --- | --- |
| `./build.sh test` | 检查全天的表针角度、键盘与鼠标操作、计时状态和静音提醒，界面快照写入 `build/snapshots/` |
| `./build.sh timing` | 采样约 25 秒，输出整秒回调和开始绘制的延迟，单位为毫秒 |
| `./build.sh icon` | 用 [tools/Icon.m](tools/Icon.m) 重新生成应用图标 |

## 开源许可

代码采用 [MIT 许可证](LICENSE)。应用使用 macOS 提供的系统符号和提示音，仓库不分发系统音频文件。
