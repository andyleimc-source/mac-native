-- 在 macOS 日历(Calendar.app)创建事件
-- 用法: osascript calendar-add.applescript "标题" "YYYY-MM-DD HH:MM" [时长分钟] [日历名] [备注] [提前提醒分钟] [地点]
-- 例:   osascript calendar-add.applescript "牙医" "2026-07-01 15:00" 60 "日历" "带病历" 30 "上海市徐汇区xx路xx号"
-- 说明: 时长默认30;日历名默认"日历";提醒分钟>0则提前N分钟弹,缺省只在事件当时弹;地点可选。
on run argv
	if (count of argv) < 2 then error "至少需要 标题 和 \"YYYY-MM-DD HH:MM\""
	set theTitle to item 1 of argv
	set dateStr to item 2 of argv
	set durMin to 30
	if (count of argv) ≥ 3 and item 3 of argv is not "" then set durMin to (item 3 of argv) as integer
	set calName to "日历"
	if (count of argv) ≥ 4 and item 4 of argv is not "" then set calName to item 4 of argv
	set theNotes to ""
	if (count of argv) ≥ 5 then set theNotes to item 5 of argv
	set alarmMin to -1
	if (count of argv) ≥ 6 and item 6 of argv is not "" then set alarmMin to (item 6 of argv) as integer
	set theLocation to ""
	if (count of argv) ≥ 7 then set theLocation to item 7 of argv

	set startDate to my parseDate(dateStr)
	set endDate to startDate + (durMin * minutes)

	tell application "Calendar"
		tell calendar calName
			set ev to make new event with properties {summary:theTitle, start date:startDate, end date:endDate, description:theNotes}
			if theLocation is not "" then set location of ev to theLocation
			-- 事件当时弹(0);若指定提前分钟,再加一个负偏移闹钟
			tell ev to make new display alarm at end with properties {trigger interval:0}
			if alarmMin > 0 then tell ev to make new display alarm at end with properties {trigger interval:(-alarmMin)}
		end tell
	end tell
	return "created: " & theTitle & " @ " & dateStr
end run

-- 数字方式构造日期,避开不同 locale 下 date 字符串解析差异
on parseDate(dateStr)
	set savedTID to AppleScript's text item delimiters
	set AppleScript's text item delimiters to " "
	set dparts to text items of dateStr
	set datePart to item 1 of dparts
	set timePart to "00:00"
	if (count of dparts) ≥ 2 then set timePart to item 2 of dparts
	set AppleScript's text item delimiters to "-"
	set ymd to text items of datePart
	set AppleScript's text item delimiters to ":"
	set hm to text items of timePart
	set AppleScript's text item delimiters to savedTID
	set d to (current date)
	set year of d to (item 1 of ymd) as integer
	set month of d to (item 2 of ymd) as integer
	set day of d to (item 3 of ymd) as integer
	set hours of d to (item 1 of hm) as integer
	set minutes of d to (item 2 of hm) as integer
	set seconds of d to 0
	return d
end parseDate
