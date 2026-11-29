class_name UIKit
extends RefCounted

# Godot 4 port of the buddy-series visual factory (school-buddy / algo-buddy).
# All screens are code-generated on a fixed 640x480 canvas.

const FONT_PATH := "res://assets/fonts/ui.ttf"
# DejaVu Sans Mono for numbers/formulas; falls back to the CJK ui font for
# Chinese characters mixed into readouts.
const CODE_FONT_PATH := "res://assets/fonts/code.ttf"
const BG := Color("0e1420")
const PANEL := Color("17202e")
const PANEL_LIGHT := Color("223044")
const LINE := Color("33445e")
const TEXT := Color("e8eaf2")
const MUTED := Color("8fa0b8")
const GREEN := Color("7dd3a8")
const GOLD := Color("f0c674")
const RED := Color("e88b8b")
const BLUE := Color("8ab8f0")
const CODE_BG := Color("0b111c")

var font_cache: Dictionary = {}
var code_font_cache: Dictionary = {}


func _ui_font_data() -> FontFile:
	var data: FontFile = load(FONT_PATH)
	return data


func font(size: int) -> Font:
	if font_cache.has(size):
		return font_cache[size]
	var result: FontFile = _ui_font_data()
	if result == null:
		return ThemeDB.fallback_font
	font_cache[size] = result
	return result


func code_font(size: int) -> Font:
	if code_font_cache.has(size):
		return code_font_cache[size]
	var result: FontFile = load(CODE_FONT_PATH)
	if result == null:
		return font(size)
	result.fallbacks = [_ui_font_data()]
	code_font_cache[size] = result
	return result


func style(background: Color, border: Color = Color(0, 0, 0, 0), radius: int = 10, border_width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	return box


func panel(parent: Node, rect: Rect2, background: Color = PANEL, border: Color = LINE, radius: int = 10, border_width: int = 1) -> Panel:
	var result := Panel.new()
	result.position = rect.position
	result.size = rect.size
	result.add_theme_stylebox_override("panel", style(background, border, radius, border_width))
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result


func label(parent: Node, text: String, rect: Rect2, size: int = 20, color: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false, mono: bool = false) -> Label:
	var result := Label.new()
	result.text = text
	result.position = rect.position
	result.size = rect.size
	result.add_theme_font_override("font", code_font(size - 1) if mono else font(size))
	result.add_theme_font_size_override("font_size", size - 1 if mono else size)
	result.add_theme_color_override("font_color", color)
	result.horizontal_alignment = align
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result


func restyle_panel(panel_node: Panel, background: Color, border: Color, border_width: int = 1) -> void:
	panel_node.add_theme_stylebox_override("panel", style(background, border, 10, border_width))


func clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
