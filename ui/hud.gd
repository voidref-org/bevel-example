extends CanvasLayer

@onready var status: Label = $Layout/Status
@onready var prompt: Label = $Layout/Prompt
@onready var details_panel: PanelContainer = $Layout/DetailsPanel
@onready var details_title: Label = $Layout/DetailsPanel/Content/Title
@onready var details_body: RichTextLabel = $Layout/DetailsPanel/Content/Body
@onready var timer: Timer = $Timer

var _clue_count := 0
var _keys: Array[String] = []
var _quote_regex := RegEx.new()


func _ready() -> void:
	_quote_regex.compile("((?<!\\w)'(?:[^']|(?<=\\w)'(?=\\w))+'(?!\\w)|\"[^\"]+\")")
	details_panel.visible = false
	call_deferred("_refresh_status")


func set_prompt(text: String) -> void:
	prompt.text = "[E] " + text if not text.is_empty() else ""


func show_clue(title: String, description: String, _total: int) -> void:
	details_title.text = title
	details_title.visible = not title.is_empty()
	details_body.text = _format_body(description)
	details_body.visible = not description.is_empty()
	details_panel.visible = details_title.visible or details_body.visible
	timer.start(1.8 if description.is_empty() else 4.5)


func _format_body(text: String) -> String:
	if text.is_empty():
		return ""

	var escaped := text.replace("[", "[lb]")
	var styled := _quote_regex.sub(escaped, "[i][color=#f0d9a8]$1[/color][/i]", true)
	return "[center]%s[/center]" % styled


func update_status(clue_count: int, keys: Array[String]) -> void:
	_clue_count = clue_count
	_keys = keys
	_refresh_status()


func _refresh_status() -> void:
	var total_clues := get_tree().get_nodes_in_group("demo_clues").size()
	var lines: Array[String] = []

	if total_clues > 0:
		lines.append("Clues: %d / %d" % [_clue_count, total_clues])
	elif _clue_count > 0:
		lines.append("Clues: %d" % _clue_count)

	if not _keys.is_empty():
		lines.append("Keys: " + ", ".join(_keys))

	status.text = "\n".join(lines)


func _on_timer_timeout() -> void:
	details_title.text = ""
	details_body.text = ""
	details_panel.visible = false
