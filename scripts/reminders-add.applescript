-- 在 macOS 提醒事项(Reminders.app)创建提醒
-- 用法: osascript reminders-add.applescript "标题" ["YYYY-MM-DD HH:MM"] [清单名] [备注] [优先级 0/1/5/9]
-- 例:   osascript reminders-add.applescript "交房租" "2026-07-01 10:00" "生活" "转给房东" 5
-- 说明: 截止时间可留空("")=无时间提醒;清单名缺省用默认清单;优先级 0无/1高/5中/9低。
on run argv
	if (count of argv) < 1 then error "至少需要 标题"
	set theTitle to item 1 of argv
	set dueStr to ""
	if (count of argv) ≥ 2 then set dueStr to item 2 of argv
	set listName to ""
	if (count of argv) ≥ 3 then set listName to item 3 of argv
	set theBody to ""
	if (count of argv) ≥ 4 then set theBody to item 4 of argv
	set prio to 0
	if (count of argv) ≥ 5 and item 5 of argv is not "" then set prio to (item 5 of argv) as integer

	tell application "Reminders"
		if listName is "" then
			set newRem to make new reminder with properties {name:theTitle, body:theBody, priority:prio}
		else
			tell list listName to set newRem to make new reminder with properties {name:theTitle, body:theBody, priority:prio}
		end if
		if dueStr is not "" then set due date of newRem to my parseDate(dueStr)
	end tell
	return "reminder created: " & theTitle
end run

on parseDate(dateStr)
	set savedTID to AppleScript's text item delimiters
	set AppleScript's text item delimiters to " "
	set dparts to text items of dateStr
	set datePart to item 1 of dparts
	set timePart to "09:00"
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
