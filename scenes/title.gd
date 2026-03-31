## 标题界面控制器
extends Control

@onready var start_btn: Button = $VBox/BtnBox/StartBtn
@onready var help_btn: Button = $VBox/BtnBox/HelpBtn
@onready var quit_btn: Button = $VBox/BtnBox/QuitBtn
@onready var history_rtl: RichTextLabel = $VBox/HistoryBox/HistoryRTL
@onready var help_overlay: PanelContainer = $HelpOverlay
@onready var help_content: RichTextLabel = $HelpOverlay/Center/VBox/Content
@onready var help_close_btn: Button = $HelpOverlay/Center/VBox/CloseBtn

func _ready() -> void:
	start_btn.pressed.connect(_on_start)
	help_btn.pressed.connect(_on_help)
	quit_btn.pressed.connect(_on_quit)
	help_close_btn.pressed.connect(_on_help_close)
	_load_score_history()
	_load_help_content()

func _on_start() -> void:
	get_tree().change_scene_to_file("res://main.tscn")

func _on_help() -> void:
	help_overlay.visible = true

func _on_help_close() -> void:
	help_overlay.visible = false

func _on_quit() -> void:
	get_tree().quit()

## 加载help.md内容
func _load_help_content() -> void:
	var help_path: String = "res://help.md"
	if not FileAccess.file_exists(help_path):
		help_content.text = "[color=#FF6666]未找到help.md文件[/color]"
		return
	
	var file: FileAccess = FileAccess.open(help_path, FileAccess.READ)
	if file == null:
		help_content.text = "[color=#FF6666]无法读取help.md文件[/color]"
		return
	
	var md_content: String = file.get_as_text()
	file.close()
	
	## 简单Markdown转BBCode
	var bbcode: String = _markdown_to_bbcode(md_content)
	help_content.text = bbcode

## 简单Markdown转纯文本（移除所有格式标记）
func _markdown_to_bbcode(md: String) -> String:
	var result: String = md
	
	## 移除代码块标记
	result = result.replace("```gdscript", "")
	result = result.replace("```", "")
	
	## 移除标题标记，保留文字
	var lines = result.split("\n")
	var new_lines: PackedStringArray = PackedStringArray()
	for line in lines:
		if line.begins_with("# "):
			new_lines.append(line.substr(2))
		elif line.begins_with("## "):
			new_lines.append(line.substr(3))
		elif line.begins_with("### "):
			new_lines.append(line.substr(4))
		elif line.begins_with("|---"):
			continue
		else:
			new_lines.append(line)
	result = "\n".join(new_lines)
	
	## 移除粗体标记
	result = result.replace("**", "")
	
	return result

## 加载并显示历史积分记录
func _load_score_history() -> void:
	var save_path: String = "user://score_history.json"
	if not FileAccess.file_exists(save_path):
		if history_rtl != null:
			history_rtl.text = "[color=#666666]暂无历史记录[/color]"
		return

	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		if history_rtl != null:
			history_rtl.text = "[color=#666666]暂无历史记录[/color]"
		return

	var json_str: String = file.get_as_text()
	file.close()
	var json: JSON = JSON.new()
	if json.parse(json_str) != OK or not (json.data is Array):
		if history_rtl != null:
			history_rtl.text = "[color=#666666]暂无历史记录[/color]"
		return

	var history: Array = json.data as Array
	if history.is_empty():
		if history_rtl != null:
			history_rtl.text = "[color=#666666]暂无历史记录[/color]"
		return

	## 显示最近10条记录（倒序，最新在前）
	var display_count: int = mini(history.size(), 10)
	var lines: Array[String] = []
	lines.append("[color=#FFD700][b]═══ 历史记录（最近%d局）═══[/b][/color]\n" % display_count)

	## 找最高分
	var best_score: int = 0
	for r: Dictionary in history:
		var s: int = int(r.get("score", 0))
		if s > best_score:
			best_score = s

	for i in range(history.size() - 1, max(history.size() - display_count - 1, -1), -1):
		var r: Dictionary = history[i]
		var score: int = int(r.get("score", 0))
		var lv: int = int(r.get("level", 0))
		var kills: int = int(r.get("kills", 0))
		var gold: int = int(r.get("gold", 0))
		var endless: int = int(r.get("endless_loop", 0))
		var ts: String = str(r.get("timestamp", ""))
		var is_best: bool = (score == best_score)

		var line: String
		if is_best:
			line = "[color=#FFD700][b]★ 最高 %d分[/b][/color]  " % score
		else:
			line = "[color=#AAAAAA]%d分[/color]  " % score
		line += "Lv.%d  击杀%d  金币%d" % [lv, kills, gold]
		if endless > 0:
			line += "  [color=#FF6600]无尽第%d轮[/color]" % endless
		line += "  [color=#555555]%s[/color]" % ts
		lines.append(line)

	if history_rtl != null:
		history_rtl.text = "\n".join(lines)
