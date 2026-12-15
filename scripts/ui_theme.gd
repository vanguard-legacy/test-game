class_name DefenseUiTheme
extends RefCounted

const PANEL_COLOR := Color("0c1d2bf5")
const PANEL_BORDER := Color("ba9456be")
const BUTTON_COLOR := Color("1c3546")
const BUTTON_HOVER_COLOR := Color("32576a")
const BUTTON_DISABLED_COLOR := Color("112431")
const TEXT_COLOR := Color("fff4d6")
const MUTED_TEXT_COLOR := Color("a2b5bb")
const VALUE_TEXT_COLOR := Color("ffcf70")


static func display_font() -> SystemFont:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "DejaVu Serif", "serif"])
	face.font_weight = 700
	return face


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = PANEL_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.shadow_color = Color("030e1bb0")
	style.shadow_size = 6
	style.shadow_offset.y = 3
	return style


static func button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = PANEL_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
