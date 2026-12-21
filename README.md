<div align="center">
  <img src="docs/clock.png" width="131" alt="时岛收起时的样子，左侧是随时间转动的表盘">
  <h1>时岛 · TimeIsle</h1>
  <p>放在 Mac 屏幕上方的小钟。点一下就能计时。</p>
  <p><a href="https://github.com/zhaoxuhao420-wq/TimeIsle/releases/latest">下载最新版</a> · <a href="#从源码运行">从源码运行</a> · <a href="docs/README.en.md">English</a> · <a href="https://github.com/zhaoxuhao420-wq/TimeIsle/issues/new/choose">反馈问题</a></p>
</div>

我想在 Mac 上有个像灵动岛一样的小钟。平时抬头看一眼时间，临时要计时，鼠标挪过去点一下就行。开始倒计时后，点回正在做的事，剩下的时间还在屏幕上方。

有个小细节我很喜欢。左边表盘的两根指针也在走，分针会跟着秒数一点点往前挪。

<p align="center">
  <img src="docs/timer.png" width="46%" alt="选择倒计时时长">
  <img src="docs/alarm.png" width="46%" alt="设置一次或每天重复的闹钟">
</p>

## 安装

**Apple 芯片 · macOS 13 或更高版本**　[下载 1.1 的应用压缩包](https://github.com/zhaoxuhao420-wq/TimeIsle/releases/download/v1.1.0/TimeIsle-1.1.0-macOS-arm64.zip)（约 49 KB） · [版本说明和校验值](https://github.com/zhaoxuhao420-wq/TimeIsle/releases/tag/v1.1.0)

解压后把 **时岛.app** 拖到「应用程序」里，双击打开。看菜单栏下方的正中间，时岛不会在程序坞里多放一个图标。想让它随登录启动，可以在「系统设置」里搜索「登录项」，把时岛加入列表。

下载版使用本地临时签名，未经 Apple 公证，macOS 可能会阻止它打开。你也可以[在自己的 Mac 上编译](#从源码运行)。目前只在 Apple 芯片上做过实机测试。

## 先试一次静音提醒

点开时钟，选「倒计时」→「1 分」，把左下角的声音切到「静音」，再点「开始倒计时」。点一下别处收起面板。一分钟后，屏幕上方会出现提醒图案。想直接看效果，点齿轮里的「预览提醒」就行。

<p align="center">
  <img src="docs/light.png" width="46%" alt="浅色主题下的颜色、声音和图案选项">
  <img src="docs/alert.png" width="46%" alt="到点时的静音图案和五分钟后再提醒按钮">
</p>

| 想做的事 | 操作 |
| --- | --- |
| 测一件事花了多久 | 选「秒表」，按空格开始或暂停，也可用回车 |
| 精确输入时长 | 点数字后直接打字，Tab 切换时、分、秒，滚轮和上下键微调 |
| 让闹钟每天响 | 设好时间，打开「每天重复」，再点「设置闹钟」 |
| 换个颜色，或把铃铛换成咖啡杯 | 点齿轮，自定义文字、背景和提醒图案 |
| 移到另一块屏幕，或退出 | 右键点小钟，选择显示器或「退出时岛」 |

**用来设闹钟前，有两件事值得知道。** 目前一次可设一个闹钟，和倒计时共用声音设置。提醒需要时岛在运行。它不会把睡眠中的 Mac 唤醒，电脑醒来后才会检查错过的提醒。

<details>
<summary>离线时，时岛怎么对时？</summary>

数字和指针读取同一份 Mac 本地时间。系统时间、时区改变或电脑唤醒时，时岛会重新安排刷新。它不连接授时服务器，所以绝对时间和 Mac 一样准。倒计时和秒表运行期间使用独立的连续时钟，改动系统时间不会让它们突然跳几分钟。

时岛用 Objective-C 和 AppKit 编写。应用本身无需联网或登录，设置存在本机。菜单里的声音来自 macOS。
</details>

<details>
<summary>如何更新或卸载？</summary>

更新前先右键退出时岛，再用新版替换原位置的应用。卸载时先退出，若自己添加过登录项，先移除该项，再将应用移到废纸篓。应用偏好设置会保留在本机。
</details>

## 从源码运行

需要 Xcode 或 Apple Command Line Tools。还没有开发工具时，先运行 `xcode-select --install`。构建使用本机架构，无需安装第三方库。

```sh
git clone https://github.com/zhaoxuhao420-wq/TimeIsle.git
cd TimeIsle
./build.sh
open "build/时岛.app"
```

如果已经在运行下载版，请先退出它，再打开自己编译的版本。想看计时逻辑，可以从 [Island.m](src/Island.m) 中的 `wallNow`、`steadyNow` 和 `schedule` 读起。

## 反馈和贡献

如果浮窗在你的屏幕上挡住了什么，欢迎[告诉我](https://github.com/zhaoxuhao420-wq/TimeIsle/issues/new/choose)你用的是内建屏还是外接屏、菜单栏是否自动隐藏，以及如何重现。截图只需要保留相关区域。

[贡献指南](CONTRIBUTING.md) · [更新记录](CHANGELOG.md) · [MIT 许可证](LICENSE)
