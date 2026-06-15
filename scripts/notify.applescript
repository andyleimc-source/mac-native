-- 弹一条 macOS 系统通知(无需打开任何 App)
-- 用法: osascript notify.applescript "正文" [标题] [副标题] [声音名]
-- 例:   osascript notify.applescript "构建完成" "CI" "main 分支" "Glass"
-- 声音名可用: Glass / Ping / Pop / Hero / Submarine 等(留空=静音)
on run argv
	if (count of argv) < 1 then error "至少需要 正文"
	set msg to item 1 of argv
	set theTitle to "提醒"
	if (count of argv) ≥ 2 and item 2 of argv is not "" then set theTitle to item 2 of argv
	set theSub to ""
	if (count of argv) ≥ 3 then set theSub to item 3 of argv
	set theSound to ""
	if (count of argv) ≥ 4 then set theSound to item 4 of argv

	if theSound is "" then
		if theSub is "" then
			display notification msg with title theTitle
		else
			display notification msg with title theTitle subtitle theSub
		end if
	else
		if theSub is "" then
			display notification msg with title theTitle sound name theSound
		else
			display notification msg with title theTitle subtitle theSub sound name theSound
		end if
	end if
	return "notified"
end run
