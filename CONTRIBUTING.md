# 给时岛提建议或改代码

中文和英文都欢迎。你不必会写 Objective-C，一组能稳定复现问题的操作就很有帮助。

## 遇到问题

先看看[已有的反馈](https://github.com/zhaoxuhao420-wq/TimeIsle/issues)。如果遇到了相同问题，补充自己的 macOS 版本和操作步骤就好。也可以[新开一个 Issue](https://github.com/zhaoxuhao420-wq/TimeIsle/issues/new/choose)。

- **提醒没响**，请说明有没有出现图案、当时是否静音、Mac 是否刚从睡眠中醒来。
- **浮窗移位**，请说明屏幕的连接顺序、哪块是主屏、菜单栏是否自动隐藏。
- **时间不一致**，请区分数字时钟、倒计时、秒表或实际响铃时间，并说明用什么作对照。

公开截图只需要相关区域。请遮掉用户名、私人路径和其他应用的内容。

## 开始改代码

Fork 仓库，从 `main` 新建分支。只改文档时检查链接和预览即可。涉及交互或计时的改动，请在已登录的 Mac 桌面中运行以下命令。

```sh
./build.sh check
```

这会编译应用、验证签名、短暂显示一个测试浮窗，然后进行约 25 秒的时间采样。测试程序和日常使用的应用是两个独立的可执行文件。也可以分开执行。

| 命令 | 适合检查什么 |
| --- | --- |
| `./build.sh` | 在 `build/时岛.app` 生成本机版本 |
| `./build.sh test` | 表针角度、键盘输入、暂停与恢复、静音、稍后提醒和两个提醒同时到点 |
| `./build.sh timing` | 每次整秒回调和开始绘制的延迟，以及数字时间是否与本地时间一致 |
| `./build.sh icon` | 用 `tools/Icon.m` 重新生成图标，仅在改动图标时需要 |

`timing` 的输出以毫秒为单位。第一列是事件类型，`tick` 行的最后一列是回调延迟，`draw` 行的第三列是开始绘制的延迟。测试不测显示器的刷新延迟，也无法判断系统时钟和外部标准时间相差多少。

## 看代码时从哪里开始

- [src/Island.m](src/Island.m) 里的 `wallNow` 和 `steadyNow` 分别处理当地时间与经过的时长。改计时逻辑时要考虑系统时间跳变。
- `schedule` 决定下一次刷新，`checkTime` 合并同一时刻到期的提醒。可在 [tests/Verify.inc](tests/Verify.inc) 增加复现步骤。
- 面板绘制和点击区域放在一起。改过尺寸后，看看 `build/snapshots/` 下的截图，再实际点一次边缘按钮。

一个 PR 尽量解决一个问题。请写明为什么改、怎样复现、怎样验证。若有视觉变化，附上收起和展开的截图即可。项目希望保持离线、轻量，涉及网络请求、后台进程或新增权限的想法，欢迎先开 Issue 讨论。

## English

Bug reports and pull requests are welcome in either language. For display issues, include monitor layout and menu bar behavior. For missed alerts, mention whether an icon appeared, the mute setting and any sleep or time zone changes. Remove personal information from screenshots and logs.

Branch from `main`. Run `./build.sh check` on a logged-in Mac for code changes. The command builds the app, runs UI and timer checks, then samples the clock for about 25 seconds. For documentation changes, preview the page and verify its links. Keep each PR focused and explain how you tested it.
