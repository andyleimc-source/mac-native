---
name: mac-native
description: Use when the user wants to create or control native macOS apps from the command line — add a Calendar event, create a Reminder, make a Note, or pop a system notification. Triggers include "建个日历/日程", "提醒我", "记到备忘录", "建个提醒事项", "弹个通知", "create a calendar event", "add a reminder", "make a note". macOS only (AppleScript / osascript).
---

# mac-native — drive native macOS apps via AppleScript

Run the bundled `osascript` scripts to create items in Calendar / Reminders / Notes, or fire a system notification. No third-party API, no cloud, no cost — operates the local apps directly (Calendar/Reminders/Notes sync to iCloud automatically).

Scripts live in `scripts/` under this skill's base directory. All take arguments via `on run argv`, so quotes/Chinese text are safe — **never** hand-build inline AppleScript strings.

## Quick reference

| 想做 | 命令(在 skill 目录下) |
|---|---|
| 加日历事件 | `osascript scripts/calendar-add.applescript "标题" "YYYY-MM-DD HH:MM" [时长分] [日历名] [备注] [提前提醒分]` |
| 加提醒事项 | `osascript scripts/reminders-add.applescript "标题" ["YYYY-MM-DD HH:MM"] [清单] [备注] [优先级0/1/5/9]` |
| 加备忘录 | `osascript scripts/notes-add.applescript "标题" "正文(可HTML)" [文件夹]` |
| 弹系统通知 | `osascript scripts/notify.applescript "正文" [标题] [副标题] [声音名]` |

省略可选参数就用默认;留空占位用 `""`。各脚本头部注释有示例和默认值。

## Notes

- **日历默认日历名是「日历」**(中文系统);别的机器先用 `osascript -e 'tell application "Calendar" to get name of every calendar'` 查。
- 日历脚本默认在事件当时弹提醒;给「提前提醒分」会再加一个提前 N 分钟的闹钟。
- 备忘录正文支持 HTML(`<b>` `<br>` `<ul><li>` 等);删除是进「最近删除」,非彻底删。
- 通知声音名:`Glass`/`Ping`/`Pop`/`Hero`/`Submarine`,留空=静音。

## Gotchas (踩过的坑)

- **中文 locale 下 `tell ev` 块写法会语法报错**(`-2741 expected , but found class name`);脚本统一用单行 `tell ev to make ...`。
- **两词属性(`due date`/`start date`)不能放在 `tell` 块外的 record 字面量**;要进 `tell application` 块后单独 `set ... of ... to ...`。
- 日期一律数字方式构造(`set year of d to ...`),不依赖 `date "字符串"` 解析,跨 locale 才稳。

## 扩展(以后加新能力)

往 `scripts/` 加一个新的 `<app>-<动作>.applescript`(沿用 `on run argv`),再到上面表格加一行。可扩展方向:通讯录 Contacts、信息 Messages(发 iMessage)、Finder 文件操作、系统(音量/专注模式/锁屏)、`shortcuts run <名字>` 桥接快捷指令。
