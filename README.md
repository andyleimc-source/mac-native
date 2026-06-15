# mac-native

从命令行操作 macOS 原生 App 的一组 AppleScript —— 建日历事件、提醒事项、备忘录、弹系统通知。无第三方 API、不联网、不花钱,直接驱动本地 App(Calendar/Reminders/Notes 会自动同步到 iCloud)。

同时是一个 [Agent Skill](https://agentskills.io)(根目录 `SKILL.md`),供 Claude Code 等调用。

## 用法

所有脚本通过 `on run argv` 接收参数,引号/中文文本都安全。

```bash
# 日历事件:标题 时间 [时长分] [日历名] [备注] [提前提醒分]
osascript scripts/calendar-add.applescript "牙医" "2026-07-01 15:00" 60 "日历" "带病历" 30

# 提醒事项:标题 [时间] [清单] [备注] [优先级 0无/1高/5中/9低]
osascript scripts/reminders-add.applescript "交房租" "2026-07-01 10:00" "生活" "转给房东" 5

# 备忘录:标题 正文(可HTML) [文件夹]
osascript scripts/notes-add.applescript "会议纪要" "<b>要点</b><br>1. 一<br>2. 二" "工作"

# 系统通知:正文 [标题] [副标题] [声音名]
osascript scripts/notify.applescript "构建完成" "CI" "main 分支" "Glass"
```

省略尾部可选参数即用默认;中间留空占位用 `""`。

## 安装为 Claude Code skill

```bash
ln -s "$PWD" ~/.claude/skills/mac-native
```

## 已知坑

- 中文 locale 下 AppleScript `tell ev` 块写法会语法报错,脚本统一用单行 `tell ev to make ...`。
- 两词属性(`due date`/`start date`)不能放在 `tell` 块外的 record 字面量,需进 `tell application` 块后单独 set。
- 日期一律数字方式构造,不依赖 `date "字符串"` 解析,跨 locale 才稳。
- 日历名在中文系统默认为「日历」;查全部:`osascript -e 'tell application "Calendar" to get name of every calendar'`。

## 平台

仅 macOS。首次运行某个 App 脚本时,系统会弹「自动化」授权,需允许终端/调用方控制对应 App(系统设置 → 隐私与安全性 → 自动化)。

## 扩展

往 `scripts/` 加 `<app>-<动作>.applescript`(沿用 `on run argv`),更新 `SKILL.md` 表格。方向:通讯录、信息(iMessage)、Finder、系统(音量/专注/锁屏)、`shortcuts run` 桥接快捷指令。

## License

MIT
