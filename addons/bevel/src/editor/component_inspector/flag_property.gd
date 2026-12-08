@tool
extends EditorProperty
## Compact flag grid following Godot's layer inspector layout, with Bevel flag names.


class FlagGrid extends Control:
	signal mask_changed(mask: int)

	const FLAGS_PER_BLOCK := 8
	const BLOCKS := 4

	var settings_path: String
	var mask := 0
	var read_only := false
	var expanded := false

	func _ready() -> void:
		mouse_exited.connect(queue_redraw)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
			update_minimum_size()
			queue_redraw()

	func _cell_size() -> int:
		var font := get_theme_font(&"font", &"Label")
		var font_size := get_theme_font_size(&"font_size", &"Label")

		return ceili(font.get_height(font_size)) + get_theme_constant(&"cell_padding", &"BevelFlags")

	func _blocks_per_row() -> int:
		var block_width := 4 * (_cell_size() + 1) + 3

		return clampi(floori((size.x - 20.0) / block_width), 1, BLOCKS)

	func _get_minimum_size() -> Vector2:
		var rows := ceili(float(BLOCKS) / _blocks_per_row()) if expanded else 1

		return Vector2(0, 5 + rows * (2 * (_cell_size() + 1) + 3))

	func _cell(index: int) -> Rect2:
		var side := _cell_size()
		var step := side + 1
		@warning_ignore("integer_division")
		var block := index / FLAGS_PER_BLOCK
		var per_row := _blocks_per_row()
		@warning_ignore("integer_division")
		var row := block / per_row
		var offset := index % FLAGS_PER_BLOCK

		return Rect2(
			4 + (block % per_row) * (4 * step + 3) + (offset % 4) * step,
			3 + row * (2 * step + 3) + (step if offset >= 4 else 0),
			side, side,
		)

	func _visible_count() -> int:
		return 32 if expanded else _blocks_per_row() * FLAGS_PER_BLOCK

	func _flag_at(point: Vector2) -> int:
		for index in _visible_count():
			if _cell(index).has_point(point):
				return index

		return -1

	func _arrow_area() -> Rect2:
		var cell := _cell(_blocks_per_row() * FLAGS_PER_BLOCK - 1)

		return Rect2(cell.end.x + 2, cell.position.y, 14, cell.size.y)

	func _draw() -> void:
		var font := get_theme_font(&"font", &"Label")
		var font_size := get_theme_font_size(&"font_size", &"Label")
		var enabled_color := get_theme_color(&"enabled", &"BevelFlags")
		var disabled_color := get_theme_color(&"disabled", &"BevelFlags")
		var hovered_color := get_theme_color(&"hovered", &"BevelFlags")
		var text_color := get_theme_color(&"text", &"BevelFlags")
		var hovered := _flag_at(get_local_mouse_position()) if not read_only else -1

		for index in _visible_count():
			var cell := _cell(index)
			var enabled := bool(mask & (1 << index))
			var fill := enabled_color if enabled else disabled_color

			if hovered == index:
				fill = hovered_color

			draw_rect(cell, fill)
			var offset := (cell.size.y - font.get_height(font_size)) * 0.5
			var baseline := cell.position + Vector2(0, offset + font.get_ascent(font_size))
			draw_string(
				font,
				baseline,
				str(index + 1),
				HORIZONTAL_ALIGNMENT_CENTER,
				cell.size.x,
				font_size,
				text_color,
			)

		if _blocks_per_row() < BLOCKS:
			var arrow := get_theme_icon(&"arrow", &"Tree")
			var area := _arrow_area()
			var icon_size := arrow.get_size()
			var origin := area.get_center() - icon_size / 2

			if expanded:
				origin.y += icon_size.y
				icon_size.y *= -1

			draw_texture_rect(arrow, Rect2(origin, icon_size), false, text_color)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			queue_redraw()

		if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
			return

		if _blocks_per_row() < BLOCKS and _arrow_area().has_point(event.position):
			expanded = not expanded
			update_minimum_size()
			queue_redraw()
			accept_event()
			return

		var index := _flag_at(event.position)

		if index >= 0 and not read_only:
			mask ^= 1 << index
			mask_changed.emit(mask)
			queue_redraw()
			accept_event()

	func _get_tooltip(point: Vector2) -> String:
		var index := _flag_at(point)

		if index < 0:
			return ""

		var number := index + 1
		var name := str(ProjectSettings.get_setting(setting_key(index), "")).strip_edges()

		return name if not name.is_empty() else "Flag %d" % number


	func setting_key(index: int) -> String:
		return "%s/flag_%02d" % [settings_path, index + 1]


const EDIT_NAMES := 32
var _grid: FlagGrid
var _menu: MenuButton
var _name_dialog: ConfirmationDialog
var _name_fields: Array[LineEdit] = []
var _domain_label: String


func setup(settings_path: String, domain_label: String, appearance: Theme) -> void:
	_domain_label = domain_label
	_grid = FlagGrid.new()
	_grid.settings_path = settings_path
	_grid.theme = appearance
	_grid.mask_changed.connect(func(value: int): emit_changed(get_edited_property(), value))
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.clip_contents = true
	add_child(row)
	row.add_child(_grid)
	set_bottom_editor(row)

	_menu = MenuButton.new()
	_menu.flat = true
	_menu.set_accessibility_name("Flag options")
	_menu.tooltip_text = "Flag options"
	row.add_child(_menu)
	_update_menu_icons()
	var popup := _menu.get_popup()
	popup.hide_on_checkable_item_selection = false
	popup.about_to_popup.connect(_populate_menu)
	popup.id_pressed.connect(_menu_selected)


func _update_property() -> void:
	if _grid and get_edited_object():
		_grid.mask = int(get_edited_object().get(get_edited_property()))
		_grid.queue_redraw()
		_sync_menu_checks()


func _set_read_only(read_only: bool) -> void:
	if _grid:
		_menu.disabled = read_only
		_grid.read_only = read_only
		_grid.queue_redraw()



func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and _menu:
		_update_menu_icons()


func _update_menu_icons() -> void:
	_menu.icon = get_theme_icon(&"GuiTabMenuHl", &"EditorIcons")


func _populate_menu() -> void:
	var popup := _menu.get_popup()
	popup.clear()

	for index in EDIT_NAMES:
		var name := str(ProjectSettings.get_setting(_grid.setting_key(index), "")).strip_edges()

		if not name.is_empty():
			popup.add_check_item(name, index)

	if popup.item_count == 0:
		popup.add_item("No Named Flags", EDIT_NAMES + 1)
		popup.set_item_disabled(0, true)

	popup.add_separator()
	popup.add_icon_item(get_theme_icon(&"Edit", &"EditorIcons"), "Edit Flag Names", EDIT_NAMES)
	_update_property()


func _sync_menu_checks() -> void:
	var popup := _menu.get_popup()

	for item in popup.item_count:
		var index := popup.get_item_id(item)

		if popup.is_item_checkable(item) and index >= 0 and index < EDIT_NAMES:
			popup.set_item_checked(item, bool(_grid.mask & (1 << index)))


func _menu_selected(index: int) -> void:
	if index == EDIT_NAMES:
		_show_name_dialog()
	elif index >= 0 and index < EDIT_NAMES:
		_grid.mask ^= 1 << index
		_grid.queue_redraw()
		_sync_menu_checks()
		emit_changed(get_edited_property(), _grid.mask)


func _show_name_dialog() -> void:
	if not _name_dialog:
		_name_dialog = ConfirmationDialog.new()
		_name_dialog.ok_button_text = "Save"
		_name_dialog.title = "Edit %s Flag Names" % _domain_label
		_name_dialog.confirmed.connect(_save_names)
		add_child(_name_dialog)

		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_name_dialog.add_child(scroll)
		var fields := GridContainer.new()
		fields.columns = 2
		fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(fields)

		for index in EDIT_NAMES:
			var label := Label.new()
			label.text = str(index + 1)
			fields.add_child(label)
			var field := LineEdit.new()
			field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fields.add_child(field)
			_name_fields.append(field)

	for index in _name_fields.size():
		_name_fields[index].text = str(ProjectSettings.get_setting(_grid.setting_key(index), ""))

	_name_dialog.popup_centered(Vector2i(360, 420))


func _save_names() -> void:
	var original: Dictionary[String, String] = {}

	for index in _name_fields.size():
		var key := _grid.setting_key(index)
		var before := str(ProjectSettings.get_setting(key, ""))
		var after := _name_fields[index].text.strip_edges()

		if before != after:
			original[key] = before
			ProjectSettings.set_setting(key, after)

	if original.is_empty():
		return

	var error := ProjectSettings.save()

	if error != OK:
		for key in original:
			ProjectSettings.set_setting(key, original[key])

		push_error("Could not save flag names: %s" % error_string(error))
