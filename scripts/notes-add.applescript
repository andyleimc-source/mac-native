-- 在 macOS 备忘录(Notes.app)创建笔记
-- 用法: osascript notes-add.applescript "标题" "正文(可含 HTML)" [文件夹名]
-- 例:   osascript notes-add.applescript "会议纪要" "<b>要点</b><br>1. ...<br>2. ..." "工作"
-- 说明: 正文支持 HTML(<b> <br> <ul><li> 等);文件夹缺省进默认文件夹,指定但不存在则自动建。
on run argv
	if (count of argv) < 2 then error "至少需要 标题 和 正文"
	set theTitle to item 1 of argv
	set theBody to item 2 of argv
	set folderName to ""
	if (count of argv) ≥ 3 then set folderName to item 3 of argv
	-- 标题作为正文首行(Notes 用正文首行当标题),保证标题显示正确
	set fullBody to "<div><b>" & theTitle & "</b></div>" & theBody

	tell application "Notes"
		if folderName is "" then
			make new note with properties {name:theTitle, body:fullBody}
		else
			if not (exists folder folderName) then make new folder with properties {name:folderName}
			tell folder folderName to make new note with properties {name:theTitle, body:fullBody}
		end if
	end tell
	return "note created: " & theTitle
end run
