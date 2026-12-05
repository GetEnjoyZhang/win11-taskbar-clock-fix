# Win11 任务栏时钟看不清？一键修复

**换了浅色壁纸之后，任务栏右下角的时间 / 日期和托盘图标“消失”了？**

多半是因为用了 [TranslucentTB](https://github.com/TranslucentTB/TranslucentTB) 之类的工具把任务栏设成了**全透明**：时钟是白色文字，直接融进了浅色壁纸。时钟其实还在，只是看不见。

这个脚本一键把时钟文字在 **黑色 / 白色** 之间切换：保留全透明任务栏和你的壁纸，不改动应用的深浅色模式，不需要管理员权限。

![修复前后示意](docs/preview.png)

## 使用方法

1. 打开 [TaskbarClockFix.bat](https://github.com/GetEnjoyZhang/win11-taskbar-clock-fix/blob/main/TaskbarClockFix.bat)，点右上角的下载图标 **Download raw file**（单文件，无需安装）。
   也可以点本页的 `Code → Download ZIP`。
2. 双击运行，按提示输入 `1` 或 `2`：

   | 输入 | 效果 | 什么时候选 |
   |---|---|---|
   | `1` | 时钟变**黑字** | 壁纸偏浅色（白、米白、浅灰……） |
   | `2` | 时钟变**白字** | 壁纸偏深色 |

3. 搞定。任务栏会立刻刷新；如果没有变化，注销后重新登录一次。

已在 Windows 11（内部版本 26300）+ TranslucentTB 2026.2 上验证。

> **首次运行的提示**：Windows 可能弹出「Windows 已保护你的电脑」，点「更多信息 → 仍要运行」即可。这是 Windows 对所有从网上下载的脚本都会给的提示。脚本只有一个纯文本文件，内容全部可读，改了什么见下文。
> 如果被 Windows Defender 或其他杀毒软件拦截，建议先读完源码，再自行决定是否放行。

命令行方式（可选）：

```bat
TaskbarClockFix.bat black    :: 黑字（适合浅色壁纸）
TaskbarClockFix.bat white    :: 白字（适合深色壁纸）
TaskbarClockFix.bat status   :: 只查看当前设置，不做修改
```

## 它改了什么？

Windows 11 没有单独设置时钟颜色的开关，任务栏文字颜色跟随「设置 → 个性化 → 颜色 → 选择模式」里的 **Windows 模式**：浅色 = 黑字，深色 = 白字。
另外，「在开始菜单和任务栏上显示主题色」打开时，任务栏内容会被强制成白色。

所以脚本只修改当前用户的两个注册表值，等同于手动去「设置」里切换：

| 注册表值 | 选 `1`（黑字） | 选 `2`（白字） |
|---|---|---|
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize\SystemUsesLightTheme` | `1`（Windows 模式 = 浅色） | `0`（深色） |
| `…\Personalize\ColorPrevalence`（主题色用于开始菜单和任务栏） | `0`（关闭） | 恢复成你原来的设置 |

- **「应用模式」不会被修改**，应用和文件资源管理器保持原来的深色或浅色。
- 第一次切到黑字时，脚本会把你原来的「主题色」开关状态记在 `HKCU\Software\TaskbarClockColorFix`，切回白字时自动恢复并删除这条记录。

## 常见问题

**选 `1` 之后，开始菜单变成浅色了？**
正常现象。开始菜单、搜索、通知等系统界面都跟随 Windows 模式。不借助第三方工具的话，这是让任务栏时钟变黑字的唯一办法。

**不想让开始菜单变浅色？**
换个思路，让任务栏不再完全透明，白色时钟就能看清：
- TranslucentTB：把「桌面」状态从 Clear 改成 Acrylic 或 Blur，并给颜色加一点深色（例如 `#00000099`）。
- 或者用 [Windhawk](https://windhawk.net/) 的 *Taskbar Clock Customization* 模块单独给时钟指定颜色。

**选了黑字还是看不清？**
壁纸右下角可能是深色的，改选 `2`（白字）。动态壁纸如果在浅色和深色之间变化，没有哪种颜色能一直清楚。

**怎么恢复原样？**
再运行一次脚本选 `2`，或者到「设置 → 个性化 → 颜色」里手动改回去。

**支持 Windows 10 吗？**
脚本是按 Windows 11 写的，在 Windows 10 上没有测试过。

## English

**Problem:** After making the taskbar fully transparent with TranslucentTB (or a similar tool), the white clock and tray icons vanish against a light wallpaper.

**Fix:** Windows 11 has no separate setting for the taskbar clock color. It follows the *Windows mode* (light = black text, dark = white text), so this script switches that mode for you and leaves *app mode* untouched.

1. Open [TaskbarClockFix.bat](https://github.com/GetEnjoyZhang/win11-taskbar-clock-fix/blob/main/TaskbarClockFix.bat) and click **Download raw file**.
2. Double-click it and choose `1` for a black clock (light wallpapers) or `2` for a white clock (dark wallpapers).

No admin rights are required. Only two values under `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` are changed: `SystemUsesLightTheme` and `ColorPrevalence`. If SmartScreen warns you, choose *More info → Run anyway*. It is a single plain-text script.

Note: choosing the black clock switches Windows mode to light, so Start, Search and notifications become light as well.

## License

[MIT](LICENSE)
