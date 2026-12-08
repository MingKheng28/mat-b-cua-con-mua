extends CanvasLayer

var root: Control
var overlay: Control
var hud: Control
var title_text: Label
var body_text: Label
var prompt_text: Label
var goal_text: Label
var status_text: Label
var caption: Label
var buttons: VBoxContainer
var content_scroll: ScrollContainer
var serif := SystemFont.new()
var sans := SystemFont.new()
var paper:=Color("#eae5d6")
var mint:=Color("#acc8bb")
var gold:=Color("#e6bd83")
var zoom:=1.0
var caption_panel: PanelContainer

func stretch(c:Control):
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func label(s:String,points:int,col:Color,use_serif:=false)->Label:
	var l:=Label.new()
	l.text=s
	l.add_theme_font_override("font",serif if use_serif else sans)
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",col)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l
func style(bg:Color,border:Color,thick:=0)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(thick)
	s.set_corner_radius_all(3)
	s.content_margin_left=15
	s.content_margin_right=15
	s.content_margin_top=8
	s.content_margin_bottom=8
	return s
func setup():
	serif.font_names=PackedStringArray(["Georgia","Noto Serif","Times New Roman"])
	sans.font_names=PackedStringArray(["Segoe UI","Noto Sans","Arial"])
	root=Control.new()
	add_child(root)
	stretch(root)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud=Control.new()
	root.add_child(hud)
	stretch(hud)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var top:=PanelContainer.new()
	top.position=Vector2(30,24)
	top.add_theme_stylebox_override("panel",style(Color("#142323dc"),mint))
	hud.add_child(top)
	goal_text=label("",17,paper)
	top.add_child(goal_text)
	var status_panel:=PanelContainer.new()
	status_panel.position=Vector2(30,74)
	status_panel.add_theme_stylebox_override("panel",style(Color("#142323a8"),Color("#63756a")))
	hud.add_child(status_panel)
	status_text=label("",14,mint)
	status_panel.add_child(status_text)
	var dot:=label("·",30,paper)
	hud.add_child(dot)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.offset_left=-5
	dot.offset_top=-21
	prompt_text=label("",18,paper)
	prompt_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt_text.add_theme_constant_override("outline_size",5)
	prompt_text.add_theme_color_override("font_outline_color",Color("#152624"))
	hud.add_child(prompt_text)
	prompt_text.anchor_top=.55
	prompt_text.anchor_bottom=.62
	prompt_text.anchor_right=1
	caption_panel=PanelContainer.new()
	hud.add_child(caption_panel)
	caption_panel.anchor_left=.16
	caption_panel.anchor_right=.84
	caption_panel.anchor_top=.64
	caption_panel.anchor_bottom=.80
	caption_panel.add_theme_stylebox_override("panel",style(Color("#142322ee"),mint))
	caption=label("",21,paper)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption_panel.add_child(caption)
	caption_panel.hide()
func clear_panel():
	if overlay:
		root.remove_child(overlay)
		overlay.queue_free()
		overlay=null
	hud.show()
func button(s:String,cb:Callable,tint:=false)->Button:
	var b:=Button.new()
	b.text=s
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",sans)
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",paper)
	b.add_theme_stylebox_override("normal",style(Color("#344c46") if tint else Color("#283a37"),Color("#607b70"),1))
	b.add_theme_stylebox_override("hover",style(Color("#49645a"),mint,1))
	b.add_theme_stylebox_override("pressed",style(Color("#526555"),gold,1))
	b.add_theme_stylebox_override("focus",style(Color(0,0,0,0),gold,2))
	b.custom_minimum_size.y=40
	b.pressed.connect(cb)
	return b
func page(kicker:String,title:String,body:String,options:Array,cover:=false):
	clear_panel()
	hud.hide()
	overlay=Control.new()
	root.add_child(overlay)
	stretch(overlay)
	if cover:
		var image:=TextureRect.new()
		image.texture=preload("res://art/hero.jpg")
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		overlay.add_child(image)
		stretch(image)
	var shade:=ColorRect.new()
	shade.color=Color("#06151238") if cover else Color("#0a151640")
	overlay.add_child(shade)
	stretch(shade)
	var panel:=PanelContainer.new()
	overlay.add_child(panel)
	panel.anchor_left=.035
	panel.anchor_right=.54 if cover else .62
	panel.anchor_top=.06
	panel.anchor_bottom=.94
	var frame:=style(Color("#132624ed") if cover else Color("#182c29fa"),Color("#63756a"),1)
	frame.content_margin_left=32
	frame.content_margin_right=30
	frame.content_margin_top=25
	frame.content_margin_bottom=23
	panel.add_theme_stylebox_override("panel",frame)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",9)
	panel.add_child(col)
	col.add_child(label(kicker.to_upper(),14,gold))
	title_text=label(title,43 if cover else 32,paper,true)
	title_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title_text)
	var line:=HSeparator.new()
	col.add_child(line)
	content_scroll=ScrollContainer.new()
	content_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content_scroll.follow_focus=true
	col.add_child(content_scroll)
	var inside:=VBoxContainer.new()
	inside.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	inside.add_theme_constant_override("separation",13)
	content_scroll.add_child(inside)
	body_text=label(body,roundi(19*zoom),paper)
	body_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	inside.add_child(body_text)
	buttons=VBoxContainer.new()
	buttons.add_theme_constant_override("separation",6)
	inside.add_child(buttons)
	for i in options.size():
		var opt:Array=options[i]
		var b:=button(opt[0],opt[1],i==0)
		buttons.add_child(b)
	if buttons.get_child_count():
		buttons.get_child(0).grab_focus()
		content_scroll.set_deferred("scroll_vertical",0)
func subtitle(s:String):
	caption.text=s
	caption.add_theme_font_size_override("font_size",roundi(21*zoom))
	caption_panel.visible=not s.is_empty()
