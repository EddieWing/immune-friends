extends Node2D
const Simulation = preload("res://scripts/simulation.gd")
const ArenaView = preload("res://scripts/arena_view.gd")
var sim=Simulation.new()
var ui_new=true
var field_new=true
var visor_new=true
var hud_a: Control
var settings_button: Button
var cell_tuner=preload("res://scripts/ui/cell_tuner.gd").new()
var gym_mode=false
var gym_return={}
var gym_tool={}
var gym_setup={}
var lab_tools: Control
var ui: Control
var view: Node2D
var shop: HBoxContainer
var stats: Label
var phase_panel: PanelContainer
var incoming_tween: Tween
var detail: RichTextLabel
var incoming: RichTextLabel
var message: Label
var start_button: Button
var dock_play: Button
var freeze_button: Button
var xp_button: Button
var sell_button: Button
var modal: Control
var modal_panel: PanelContainer
var selected={}
var dragging=false
var rotating=false
var dragging_blood=-1
var dragging_virus={}
var panning=false
var pan_previous=Vector2.ZERO
var mouse_offset=Vector2.ZERO
var board_rect=Rect2(0,0,1440,900)
var last_phase=""
var menu_open=true
var main_menu: Control
var menu_tagline: Label
var menu_transition: Tween
var entering_game=false
var hud_opacity=1.0
var menu_time=0.0
const SIMULATION_STEP=1.0/60.0
const MAX_SIMULATION_STEPS_PER_FRAME=60
const SIMULATION_FRAME_BUDGET_US=10000
var clock_accum=0.0
var clock_sim=null
var clock_phase=""
var clock_revision=-1
var battle_worker=null
var battle_worker_sim=null
var battle_worker_fps_cap=0
const BattleWorker=preload("res://scripts/workers/battle_worker.gd")
const WorkerSnapshot=preload("res://scripts/workers/snapshot.gd")
var visuals=preload("res://scripts/cell_visuals.gd").new()
var settings_path="user://settings.cfg"
var symbol_font: Font
var audio: AudioStreamPlayer
var ambient: AudioStreamPlayer
var bottom_panel: PanelContainer
var shop_toggle: Button
var camera_input_focused=true
var auto_camera=true
var core_feedback=preload("res://scripts/core_feedback.gd").new()
var core_shake_offset=Vector2.ZERO
var camera_director=preload("res://scripts/camera_director.gd").new()
var camera_phase=""
var camera_requested=0.88
var camera_warning_sources=[]
var catalogue_key=""
var catalogue_text: RichTextLabel
var volumes=[0.45,0.3,0.6,0.3]
var settings=ConfigFile.new()
var tutorial_guide: PanelContainer
var card_refresh_delay=0.0
var save_path="user://run.json"
var battle_replay=preload("res://scripts/battle_replay.gd").new()
var detail_panel: PanelContainer
var detail_icon: TextureRect
var detail_key=""
var inspected_cell=-1
var inspected_virus={}
var detail_virus: Control
var term_panel: PanelContainer
var term_text: RichTextLabel
var income_panel: PanelContainer
var currency_panel: PanelContainer
var capacity_panel: PanelContainer
var round_label: Label
var refresh_button: Button
var shop_page=0
var previous_button: Button
var next_button: Button
var pending_offer={}
var shop_collapsed=false
var preview_wave=[]
var showing_recap=false
var results_pending=false
var results_delay=0.0
var results_stage=""
const RESULTS_PAUSE=1.25
const LAUNCH_SECONDS=0.9
var launch_remaining=0.0
var preview_sources=[]
var preview_emitters=[]
var preview_center=Vector2.ZERO
var shade: ColorRect
var speed_buttons=[]
var playback_speed=1
var paused=false
var dock: Control
var dock_tween: Tween
var dock_open=true
var scanner: Control
var card_cell={}
var card_anchor=Vector2(720,780)
var zoom_target=0.88
var water_time=0.0
var background_motion=1.0
var optical_intensity=1.0
var refocus_intensity=1.0
var flash_intensity=1.0
var camera_optics=preload("res://scripts/camera_optics.gd").new()
var overview=false
var overview_focus=Vector2.ZERO
var camera_return_target=Vector2.INF
var refocus_layer: ColorRect
var focus_cells_button: Button
var visor_radius=0.54
var visor_preparation=0.0
var background_material: ShaderMaterial
var zoom_gauge: Control
const OfferButton=preload("res://scripts/ui/offer.gd")
const FieldDrop=preload("res://scripts/ui/field_drop.gd")
const CurrencyPips=preload("res://scripts/ui/currency.gd")
const XPRing=preload("res://scripts/ui/xp_ring.gd")

func _ready():
	DisplayServer.window_set_title("Microcosm • Immune Friends — Godot")
	make_theme()
	build_ui()
	audio=AudioStreamPlayer.new()
	add_child(audio)
	if settings.load(settings_path)==OK:
		for i in range(4): volumes[i]=settings.get_value("audio",str(i),volumes[i])
	if settings.has_section("graphics"):
		settings.erase_section("graphics")
		settings.save(settings_path)
	background_motion=float(settings.get_value("comfort","motion",1.0))
	optical_intensity=float(settings.get_value("comfort","optics",1.0))
	refocus_intensity=float(settings.get_value("comfort","refocus",1.0))
	flash_intensity=float(settings.get_value("comfort","flashes",1.0))
	ui_new=bool(settings.get_value("appearance","hud",ui_new))
	field_new=bool(settings.get_value("appearance","field",field_new))
	visor_new=bool(settings.get_value("appearance","visor",visor_new))
	hud_a=preload("res://scripts/ui/hud_a.gd").new()
	hud_a.game=self
	hud_a.process_priority=10
	ui.add_child(hud_a)
	tutorial_guide=preload("res://scripts/ui/tutorial_guide.gd").new()
	tutorial_guide.game=self
	ui.add_child(tutorial_guide)
	ui.move_child(modal,ui.get_child_count()-1)
	apply_appearance()
	cell_tuner.initialize(self)
	make_ambient()
	sim.reset(Time.get_ticks_usec()%100000,12)
	center_preparation_camera(1.0)
	refresh()
	show_menu()
	var lab_layer=CanvasLayer.new()
	lab_layer.layer=20
	add_child(lab_layer)
	lab_tools=preload("res://scripts/ui/lab_tools.gd").new()
	lab_tools.game=self
	lab_layer.add_child(lab_tools)
	if "--smoke" in OS.get_cmdline_user_args():
		save_path="user://ui_smoke.json"
		modal.hide()
		menu_open=false
		sim.reset(42,12)
		for key in ["wall","seeker","orbiter","bodyguard","turret","bomb"]:
			var p=Vector2(140+(sim.cells.size()%3)*80,-130+(sim.cells.size()/3)*190)
			sim.cells.append(sim.make_cell(key,p))
		sim.tier=3
		sim.money=8
		sim.rebuild_links()
		refresh()

func make_theme():
	var theme=Theme.new()
	var ui_font=FontVariation.new()
	ui_font.base_font=ThemeDB.fallback_font
	ui_font.fallbacks=[preload("res://assets/fonts/NotoSansSymbols.ttf"),preload("res://assets/fonts/NotoSansSymbols2-Regular.ttf"),preload("res://assets/fonts/NotoSansMath-Regular.ttf")]
	symbol_font=ui_font
	theme.default_font_size=16
	theme.set_color("font_color","Label",Color("#354247"))
	theme.set_color("default_color","RichTextLabel",Color("#354247"))
	theme.set_color("font_color","Button",Color("#38454a"))
	theme.set_color("font_hover_color","Button",Color("#152c38"))
	theme.set_color("font_disabled_color","Button",Color("#a39e96"))
	theme.set_stylebox("normal","Button",style(Color("#f7f3e9"),8,Color("#c8c0b3")))
	theme.set_stylebox("hover","Button",style(Color("#fffaf0"),8,Color("#939f99")))
	theme.set_stylebox("pressed","Button",style(Color("#deddd0"),8,Color("#808e85")))
	theme.set_stylebox("disabled","Button",style(Color("#d7d1c6"),8,Color("#bdb7af")))
	theme.set_stylebox("focus","Button",style(Color(0,0,0,0),8,Color("#5b8177")))
	ui=Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.theme=theme
	add_child(ui)

func style(color, radius=12, border=Color(0,0,0,0)):
	var s=StyleBoxFlat.new()
	s.bg_color=color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(1)
	s.border_color=border
	s.content_margin_left=12
	s.content_margin_right=12
	s.content_margin_top=9
	s.content_margin_bottom=9
	return s

func round_button(control, radius):
	for state in ["normal","hover","pressed","disabled","focus"]:
		var skin=control.get_theme_stylebox(state).duplicate()
		if skin is StyleBoxFlat: skin.set_corner_radius_all(radius)
		control.add_theme_stylebox_override(state,skin)

func panel(parent, rect, color=Color("#e6ddcb")):
	var p=PanelContainer.new()
	p.position=rect.position
	p.size=rect.size
	var skin=style(color,11,Color("#b3aa9b"))
	skin.shadow_color=Color(0.05,0.10,0.13,0.22)
	skin.shadow_size=4
	skin.shadow_offset=Vector2(2,4)
	p.add_theme_stylebox_override("panel",skin)
	parent.add_child(p)
	return p

func label(parent, text, pos, size_font=16, color=Color("#e7eee7")):
	var l=Label.new()
	l.text=text
	l.position=pos
	l.add_theme_font_size_override("font_size",size_font)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func button(parent, text, action, min_size=Vector2(0,40)):
	var b=Button.new()
	b.text=text
	if text in ["⚙","⇈","⟳","❄","→","⌃","‹","›"]: b.add_theme_font_override("font",symbol_font)
	b.custom_minimum_size=min_size
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func fixed_icon_button(parent, glyph, action, dimensions, font_size):
	var b=preload("res://scripts/ui/icon_button.gd").new()
	b.glyph=glyph
	b.glyph_font=symbol_font
	b.glyph_size=font_size
	b.custom_minimum_size=dimensions
	b.size=dimensions
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func absolute_button(text, pos, size_button, action):
	var b=button(ui,text,action,size_button)
	b.position=pos
	b.size=size_button
	return b

func build_ui():
	var backdrop=TextureRect.new()
	background_material=ShaderMaterial.new()
	background_material.shader=preload("res://shaders/microscope.gdshader")
	backdrop.material=background_material
	backdrop.texture=preload("res://assets/art/microscope.png")
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.size=Vector2(1440,900)
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(backdrop)
	var field=FieldDrop.new()
	field.game=self
	field.position=board_rect.position
	field.size=board_rect.size
	field.clip_contents=true
	field.mouse_filter=Control.MOUSE_FILTER_PASS
	ui.add_child(field)
	view=ArenaView.new()
	view.position=Vector2(720,425)
	zoom_target=0.88
	view.scale=Vector2.ONE*zoom_target
	view.sim=sim
	view.visuals=visuals
	field.add_child(view)
	refocus_layer=ColorRect.new()
	refocus_layer.name="OpticalRefocus"
	refocus_layer.size=Vector2(1440,900)
	refocus_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	refocus_layer.material=ShaderMaterial.new()
	refocus_layer.material.shader=preload("res://shaders/refocus.gdshader")
	refocus_layer.hide()
	ui.add_child(refocus_layer)
	var vignette=ColorRect.new()
	vignette.name="MicroscopeVignette"
	vignette.size=Vector2(1440,900)
	vignette.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var lens_material=ShaderMaterial.new()
	lens_material.shader=preload("res://shaders/microscope_vignette.gdshader")
	vignette.material=lens_material
	ui.add_child(vignette)
	var gear=absolute_button("⚙",Vector2(24,12),Vector2(42,42),show_settings)
	settings_button=gear
	gear.add_theme_font_size_override("font_size",30)
	var gear_background=StyleBoxFlat.new()
	gear_background.bg_color=Color("#f5f1e5")
	gear_background.set_corner_radius_all(8)
	gear.add_theme_stylebox_override("normal",gear_background)
	zoom_gauge=preload("res://scripts/ui/zoom_gauge.gd").new()
	zoom_gauge.game=self
	zoom_gauge.position=Vector2(1376,320)
	zoom_gauge.size=Vector2(40,260)
	ui.add_child(zoom_gauge)
	focus_cells_button=absolute_button("Focus cells",Vector2(1320,655),Vector2(112,36),focus_shopping)
	focus_cells_button.tooltip_text="Return to the starting area at close magnification to buy cells."
	for value in [1,2,5,0]:
		var b=preload("res://scripts/ui/transport.gd").new()
		b.mode=value
		b.position=Vector2(598+speed_buttons.size()*62,12)
		b.custom_minimum_size=Vector2(54,42)
		b.size=Vector2(54,42)
		b.tooltip_text={1:"Play · normal speed",2:"Fast forward · ×2",5:"Fast forward · ×5",0:"Pause"}[value]
		b.pressed.connect(func():
			if value==0:
				paused=true
				update_transport()
			else:
				set_playback_speed(value)
				if sim.phase=="shop" and sim.reward_choices.is_empty(): start_battle())
		ui.add_child(b)
		speed_buttons.append(b)
	start_button=speed_buttons[0]
	set_playback_speed(1)
	scanner=preload("res://scripts/ui/scanner.gd").new()
	scanner.game=self
	scanner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(scanner)
	phase_panel=panel(ui,Rect2(1270,-10,146,46),Color("#ed7865"))
	round_label=Label.new()
	round_label.add_theme_font_size_override("font_size",14)
	round_label.add_theme_color_override("font_color",Color("#fff7e7"))
	round_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	round_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	phase_panel.add_child(round_label)
	detail_panel=panel(ui,Rect2(194,85,340,0),Color("#d7edefef"))
	detail_panel.get_theme_stylebox("panel").border_color=Color("#efffff")
	var paper=preload("res://scripts/ui/lab_paper.gd").new()
	detail_panel.add_child(paper)
	var column=VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	detail_panel.add_child(column)
	detail_icon=TextureRect.new()
	detail_icon.custom_minimum_size=Vector2(300,98)
	detail_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	detail_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(detail_icon)
	detail_virus=preload("res://scripts/ui/virus_preview.gd").new()
	detail_virus.custom_minimum_size=Vector2(300,98)
	column.add_child(detail_virus)
	detail_virus.hide()
	detail=RichTextLabel.new()
	detail.add_theme_font_override("normal_font",symbol_font)
	detail.bbcode_enabled=true
	detail.custom_minimum_size=Vector2(310,0)
	detail.fit_content=true
	detail.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(detail)
	sell_button=button(column,"Sell",sell_selected,Vector2(0,32))
	detail_panel.hide()
	term_panel=panel(ui,Rect2(550,85,255,150))
	term_text=RichTextLabel.new()
	term_text.bbcode_enabled=true
	term_text.custom_minimum_size=Vector2(227,0)
	term_text.fit_content=true
	term_panel.add_child(term_text)
	term_panel.hide()
	income_panel=panel(ui,Rect2(-220,350,146,0),Color("#eb7b6a"))
	incoming=RichTextLabel.new()
	incoming.bbcode_enabled=true
	incoming.add_theme_font_override("normal_font",symbol_font)
	incoming.add_theme_font_override("bold_font",symbol_font)
	incoming.custom_minimum_size=Vector2(112,0)
	incoming.scroll_active=true
	income_panel.get_theme_stylebox("panel").content_margin_left=22
	income_panel.add_child(incoming)
	dock=Control.new()
	dock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(dock)
	currency_panel=panel(dock,Rect2(170,730,112,140))
	currency_panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var pips=CurrencyPips.new()
	pips.game=self
	pips.custom_minimum_size=Vector2(112,140)
	currency_panel.add_child(pips)
	bottom_panel=panel(dock,Rect2(450,754,680,112),Color("#c5e2e63d"))
	var glass=bottom_panel.get_theme_stylebox("panel")
	glass.shadow_size=0
	glass.shadow_color=Color.TRANSPARENT
	glass.border_color=Color("#f1ffffc9")
	glass.border_width_top=2
	glass.border_width_bottom=2
	var contents=Control.new()
	contents.custom_minimum_size=Vector2(656,90)
	bottom_panel.add_child(contents)
	shop=HBoxContainer.new()
	shop.position=Vector2(28,-2)
	shop.size=Vector2(600,94)
	shop.alignment=BoxContainer.ALIGNMENT_CENTER
	shop.add_theme_constant_override("separation",4)
	contents.add_child(shop)
	previous_button=button(contents,"‹",func(): shop_page=maxi(0,shop_page-1); refresh(),Vector2(24,50))
	previous_button.position=Vector2(-4,20)
	next_button=button(contents,"›",func(): shop_page+=1; refresh(),Vector2(24,50))
	next_button.position=Vector2(636,20)
	capacity_panel=panel(dock,Rect2(350,834,88,32))
	capacity_panel.get_theme_stylebox("panel").content_margin_left=5
	capacity_panel.get_theme_stylebox("panel").content_margin_right=5
	capacity_panel.get_theme_stylebox("panel").content_margin_top=4
	capacity_panel.get_theme_stylebox("panel").content_margin_bottom=4
	stats=preload("res://scripts/ui/capacity.gd").new()
	stats.add_theme_constant_override("outline_size",0)
	stats.add_theme_font_size_override("font_size",14)
	stats.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	capacity_panel.add_child(stats)
	xp_button=fixed_icon_button(dock,"XP",func(): sim.buy_xp(); changed(),Vector2(88,88),27)
	xp_button.position=Vector2(350,740)
	round_button(xp_button,44)
	var ring=XPRing.new()
	ring.game=self
	ring.position=Vector2(9,9)
	ring.size=Vector2(70,70)
	xp_button.add_child(ring)
	refresh_button=fixed_icon_button(dock,"⟳",func(): sim.roll_shop(); shop_page=0; changed(),Vector2(52,52),30)
	refresh_button.position=Vector2(1144,754)
	freeze_button=fixed_icon_button(dock,"❄",func(): sim.frozen=not sim.frozen; changed(),Vector2(52,52),27)
	freeze_button.position=Vector2(1144,814)
	round_button(refresh_button,26)
	round_button(freeze_button,26)
	dock_play=fixed_icon_button(dock,"▶",func(): set_playback_speed(1); start_battle(),Vector2(72,72),30)
	dock_play.position=Vector2(1210,774)
	dock_play.tooltip_text="Start infection phase"
	round_button(dock_play,36)
	shop_toggle=absolute_button("⌃",Vector2(175,850),Vector2(23,28),toggle_shop)
	shop_toggle.hide()
	message=label(dock,"",Vector2(450,727),13,Color("#233d4d"))
	message.size=Vector2(680,25)
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	modal=Control.new()
	modal.size=Vector2(1440,900)
	shade=ColorRect.new()
	shade.color=Color(0.04,0.07,0.10,0.58)
	shade.size=Vector2(1440,900)
	modal.add_child(shade)
	ui.add_child(modal)
	update_zoom()

func clear_modal(title, subtitle=""):
	catalogue_key=""
	showing_recap=false
	shade.color=Color(0.04,0.07,0.10,0.46)
	for child in modal.get_children():
		if child is PanelContainer: child.queue_free()
	modal_panel=panel(modal,Rect2(440,175,560,0))
	var col=VBoxContainer.new()
	col.add_theme_constant_override("separation",12)
	modal_panel.add_child(col)
	var title_label=Label.new()
	title_label.text=title
	title_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_size_override("font_size",30)
	title_label.add_theme_color_override("font_color",Color("#42443e"))
	col.add_child(title_label)
	if subtitle!="":
		var sub=Label.new()
		sub.text=subtitle
		sub.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size=Vector2(0,0)
		sub.add_theme_color_override("font_color",Color("#65716f"))
		col.add_child(sub)
	modal.show()
	fit_modal.call_deferred(modal_panel)
	return col

func fit_modal(window):
	await get_tree().process_frame
	if not is_instance_valid(window): return
	window.size.y=window.get_combined_minimum_size().y
	window.position=(Vector2(1440,900)-window.size)*0.5
	if window.get_meta("field_report",false): window.position=Vector2(40,110)

func show_menu():
	synchronize_battle_worker()
	if gym_mode:
		leave_gym()
		return
	if entering_game: return
	menu_open=true
	zoom_target=view.scale.x
	modal.hide()
	if main_menu: main_menu.queue_free()
	main_menu=Control.new()
	main_menu.size=Vector2(1440,900)
	main_menu.mouse_filter=Control.MOUSE_FILTER_STOP
	ui.add_child(main_menu)
	var menu_background=TextureRect.new()
	menu_background.name="MenuWater"
	menu_background.size=Vector2(1440,900)
	menu_background.texture=ui.get_child(0).texture
	menu_background.material=background_material
	menu_background.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	menu_background.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	main_menu.add_child(menu_background)
	var menu_shade=ColorRect.new()
	menu_shade.size=Vector2(1440,900)
	menu_shade.color=Color(0.035,0.10,0.13,0.62)
	menu_shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	main_menu.add_child(menu_shade)
	ui.move_child(modal,ui.get_child_count()-1)
	var title=label(main_menu,"MICROCOSM",Vector2(700,320),72,Color("#e0f0ea"))
	title.size=Vector2(680,100)
	menu_tagline=label(main_menu,"Tiny Cells Big Job",Vector2(825,550),27,Color("#b5d1d3"))
	var column=VBoxContainer.new()
	column.position=Vector2(150,280)
	column.size=Vector2(370,0)
	column.add_theme_constant_override("separation",14)
	main_menu.add_child(column)
	button(column,"Continue",func(): enter_microscope(func(): pass),Vector2(370,52))
	if FileAccess.file_exists(save_path):
		button(column,"Load saved preparation",func(): enter_microscope(load_run),Vector2(370,52))
	button(column,"New run",show_run_setup,Vector2(370,52))
	if not battle_replay.last.is_empty() or FileAccess.file_exists(save_path+".replay"):
		button(column,"Replay last battle",show_battle_replay,Vector2(370,52))
	button(column,"Codex",show_codex,Vector2(370,52))
	button(column,"Gym",func(): enter_microscope(enter_gym),Vector2(370,52))
	button(column,"How to play",show_help,Vector2(370,52))
	button(column,"Quit",func(): save_run(); get_tree().quit(),Vector2(370,52))
	for control in column.get_children():
		control.add_theme_color_override("font_color",Color("#e0f0ea"))
		control.alignment=HORIZONTAL_ALIGNMENT_LEFT
		control.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		control.add_theme_font_size_override("font_size",23)
	hud_opacity=0.0
	ui.get_node("MicroscopeVignette").material.set_shader_parameter("aperture",1.65)
	apply_menu_visibility()

func apply_menu_visibility():
	view.modulate.a=hud_opacity
	for child in ui.get_children():
		if child==ui.get_child(0) or child==main_menu or child==modal or child.name=="MicroscopeVignette": continue
		if child is CanvasItem: child.modulate.a=hud_opacity

func enter_microscope(action: Callable):
	if entering_game: return
	entering_game=true
	action.call()
	# Resolve camera and optics before the first revealed frame.
	if sim.phase=="shop": center_preparation_camera(1.0)
	else:
		var focus=(board_rect.get_center()-view.position)/view.scale.x
		view.scale=Vector2.ONE
		view.position=board_rect.get_center()-focus
		zoom_target=1.0
		camera_requested=1.0
		cancel_camera_transition()
	camera_optics.previous_zoom=1.0
	camera_optics.refocus=0.0
	var tutorial=modal.visible
	modal.hide()
	menu_open=false
	var lens=ui.get_node("MicroscopeVignette").material
	var state=camera_optics.visor_state(1.0)
	visor_radius=minf(state.radius,1.2)
	visor_preparation=state.rim
	lens.set_shader_parameter("radius",visor_radius)
	lens.set_shader_parameter("preparation",visor_preparation)
	lens.set_shader_parameter("aperture",1.65)
	if tutorial:
		modal.show()
		modal.modulate.a=0.0
	menu_transition=create_tween().set_parallel(true)
	menu_transition.tween_property(main_menu,"modulate:a",0.0,0.75).set_trans(Tween.TRANS_SINE)
	menu_transition.tween_method(func(value): lens.set_shader_parameter("aperture",value),1.65,1.0,1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	menu_transition.tween_property(self,"hud_opacity",1.0,0.8).set_delay(0.45)
	if tutorial: menu_transition.tween_property(modal,"modulate:a",1.0,0.8).set_delay(0.45)
	menu_transition.chain().tween_callback(func():
		main_menu.hide()
		hud_opacity=1.0
		apply_menu_visibility()
		entering_game=false
		modal.modulate.a=1.0
		if not tutorial and results_stage=="finished" and sim.phase in ["win","lose"]: show_run_result()
		elif results_stage=="losses" and sim.phase in ["recap","win","lose"]: show_infection_results())

func show_run_setup():
	var col=clear_modal("New run","Choose a training mode. Shop level progresses separately.")
	var names=["New Player · 6 rounds · 14 Core", "Beginner · 10 rounds · 30 Core", "Intermediate · 12 rounds · 30 Core", "Trained · 12 rounds · 30 Core"]
	for index in range(names.size()):
		var mode=index
		button(col,names[index],func():enter_microscope(func():new_run([6,10,12,12][mode],mode)))
	button(col,"Back",func():modal.hide();show_menu())

func new_run(rounds,mode=3):
	synchronize_battle_worker()
	launch_remaining=0.0
	view.staging=""
	view.warning_wave=[]
	view.warning_sources=[]
	results_pending=false
	results_stage=""
	cancel_placement()
	shop_collapsed=false
	shop_page=0
	sim.experimental=bool(settings.get_value("gameplay","experimental",false))
	sim.training_mode=mode
	sim.reset(Time.get_ticks_usec()%100000,rounds)
	lab_tools.refresh_available()
	view.position=Vector2(720,425)
	view.scale=Vector2.ONE
	center_preparation_camera(1.0)
	update_zoom()
	selected={}
	menu_open=false
	modal.hide()
	last_phase=""
	changed()
	if not settings.get_value("tutorial","disabled",false): tutorial_guide.begin()
	else: tutorial_guide.active=false
	save_run()

func show_help():
	if not browsing_from_main_menu() and not gym_mode:
		modal.hide()
		settings.set_value("tutorial","disabled",false)
		tutorial_guide.begin()
		save_run()
		return
	var col=clear_modal("Take your time","Protect the red blood cells. Your team fights automatically.")
	var t=Label.new()
	t.text="1. Drag a cell from the shop onto the field for 2 Carbons.\n2. Or select an offer, then click on the field to place it.\n3. Hold and drag the round arrow to rotate a cell.\n4. Merge matching cells: the third creates an elite.\n5. Bonds automatically hold hands with nearby cells.\n6. Unspent Carbons disappear between waves.\n\nBomb hurts friendly cells too. Keep your team safe!"
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size",16)
	col.add_child(t)
	button(col,"Got it",func(): modal.hide(); menu_open=false)

func show_visual_comfort():
	var col=clear_modal("Visual comfort","Essential numbers, symbols and event signals remain visible.")
	modal_panel.set_meta("pause_for_settings",true)
	for option in [["Background motion","motion",background_motion],["Optical distortion and halos","optics",optical_intensity],["Decorative flashes","flashes",flash_intensity],["Zoom refocus","refocus",refocus_intensity]]:
		var title=Label.new()
		title.text=option[0]
		col.add_child(title)
		var slider=HSlider.new()
		slider.name="Comfort_"+option[1]
		slider.custom_minimum_size=Vector2(400,32)
		slider.min_value=0
		slider.max_value=1
		slider.step=0.1
		slider.value=option[2]
		var key=option[1]
		slider.value_changed.connect(func(v):
			settings.set_value("comfort",key,v)
			settings.save(settings_path)
			if key=="motion": background_motion=v
			elif key=="optics": optical_intensity=v
			elif key=="refocus": refocus_intensity=v
			else: flash_intensity=v)
		col.add_child(slider)
	button(col,"Back",show_settings)

func apply_appearance():
	background_material.set_shader_parameter("new_style",field_new)
	ui.get_node("MicroscopeVignette").material.set_shader_parameter("new_style",visor_new)
	view.new_field=field_new
	view.new_hud=ui_new and not gym_mode
	zoom_gauge.modern=ui_new
	settings_button.size=Vector2(44,44) if ui_new else Vector2(42,62)
	var gear_skin=style(Color("#252b2d") if ui_new else Color("#f5f1e5"),22 if ui_new else 8,Color("#655b43") if ui_new else Color.TRANSPARENT)
	settings_button.add_theme_font_size_override("font_size",18 if ui_new else 30)
	if ui_new:
		for side in ["left","right","top","bottom"]:gear_skin.set("content_margin_"+side,4)
	settings_button.add_theme_stylebox_override("normal",gear_skin)
	settings_button.add_theme_color_override("font_color",Color("#d1c398") if ui_new else Color("#38454a"))
	settings_button.set_deferred("size",Vector2(44,44) if ui_new else Vector2(42,62))
	for b in speed_buttons: b.visible=not ui_new or gym_mode
	if hud_a: hud_a.signature=""
	if not ui_new:
		dock.visible=sim.phase=="shop" and not gym_mode
		scanner.show()
	refresh()

func show_appearance():
	var col=clear_modal("Appearance","Choose each layer independently. Changes are saved on this device.")
	modal_panel.set_meta("pause_for_settings",true)
	for entry in [["HUD","hud","ui_new"],["Field","field","field_new"],["Microscope visor","visor","visor_new"]]:
		var row=HBoxContainer.new()
		col.add_child(row)
		var title=Label.new()
		title.text=entry[0]
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var choice=OptionButton.new()
		choice.name="Appearance_"+entry[1]
		choice.add_item("New")
		choice.add_item("Classic")
		choice.select(0 if get(entry[2]) else 1)
		choice.item_selected.connect(func(index):
			set(entry[2],index==0)
			settings.set_value("appearance",entry[1],index==0)
			settings.save(settings_path)
			apply_appearance())
		row.add_child(choice)
	button(col,"Back",show_settings)

func show_settings():
	var col=clear_modal("Settings","Version "+str(ProjectSettings.get_setting("application/config/version","dev")))
	modal_panel.set_meta("pause_for_settings",true)
	modal_panel.position=Vector2(430,40)
	modal_panel.size=Vector2(580,0)
	col.add_theme_constant_override("separation",8)
	for i in range(4):
		var names=["Master volume","Music","Sound effects","Frequent sounds"]
		var l=Label.new()
		l.text=names[i]
		col.add_child(l)
		var slider=HSlider.new()
		slider.custom_minimum_size.y=24
		slider.min_value=0
		slider.max_value=1
		slider.step=0.05
		slider.value=volumes[i]
		var index=i
		slider.value_changed.connect(func(v): volumes[index]=v; settings.set_value("audio",str(index),v); settings.save(settings_path); ambient.volume_db=linear_to_db(maxf(0.0001,volumes[0]*volumes[1])))
		col.add_child(slider)
	button(col,"Appearance · New / Classic",show_appearance,Vector2(272,36))
	button(col,"Visual comfort",show_visual_comfort,Vector2(272,36))
	var experimental_toggle=CheckBox.new()
	experimental_toggle.name="ExperimentalToggle"
	experimental_toggle.text="Turn on experimental"
	for color_key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		experimental_toggle.add_theme_color_override(color_key,Color("#34464c"))
	experimental_toggle.button_pressed=bool(settings.get_value("gameplay","experimental",false))
	experimental_toggle.toggled.connect(func(value): settings.set_value("gameplay","experimental",value); settings.save(settings_path))
	col.add_child(experimental_toggle)
	var experimental_note=Label.new()
	experimental_note.text="Legacy/Gym catalogue toggle. New runs use their training mode.\nOld saves keep their original catalogue and round limit."
	experimental_note.add_theme_font_size_override("font_size",13)
	col.add_child(experimental_note)
	var tutorial=CheckBox.new()
	tutorial.text="Skip tutorial when starting a run"
	tutorial.button_pressed=settings.get_value("tutorial","disabled",false)
	tutorial.toggled.connect(func(value): settings.set_value("tutorial","disabled",value); settings.save(settings_path))
	col.add_child(tutorial)
	button(col,"Toggle fullscreen",func():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN))
	var tutorials=HBoxContainer.new()
	col.add_child(tutorials)
	button(tutorials,"Reset tutorial",func(): settings.set_value("tutorial","disabled",false); settings.save(settings_path); show_help(),Vector2(272,40))
	button(tutorials,"Skip tutorial",func(): tutorial_guide.skip(); modal.hide(); menu_open=false; save_run(),Vector2(272,38))
	var atlases=HBoxContainer.new()
	col.add_child(atlases)
	button(atlases,"Cell atlas",show_catalog,Vector2(272,40))
	button(atlases,"Virus atlas",show_virus_catalog,Vector2(272,40))
	button(col,"Main menu",show_menu)
	button(col,"Back",func(): modal.hide(); menu_open=false)

func enter_gym():
	synchronize_battle_worker()
	if gym_mode: return
	cancel_placement()
	sim.release_blood()
	dragging=false
	rotating=false
	dragging_blood=-1
	gym_return={"sim":sim,"speed":playback_speed,"zoom":zoom_target,"position":view.position,"paused":paused,"auto":auto_camera}
	gym_mode=true
	sim=Simulation.new()
	cell_tuner.apply_to(sim)
	sim.experimental=bool(settings.get_value("gameplay","experimental",false))
	sim.reset(4242,12)
	lab_tools.refresh_available()
	sim.gym_mode=true
	sim.wave=[]
	sim.source_emitters=[]
	sim.offers=[]
	view.sim=sim
	view.blood_faces.states.clear()
	view.blood_faces.cursor=0
	view.blood_faces.phase=""
	view.staging=""
	view.warning_wave=[]
	view.warning_sources=[]
	view.position=Vector2(760,425)
	view.scale=Vector2.ONE*0.88
	zoom_target=0.88
	center_preparation_camera()
	auto_camera=false
	paused=false
	set_playback_speed(1)
	gym_tool={}
	gym_setup={}
	selected={}
	results_pending=false
	results_stage=""
	launch_remaining=0.0
	clock_accum=0.0
	last_phase="shop"
	modal.hide()
	refresh()

func leave_gym():
	synchronize_battle_worker()
	if not gym_mode: return
	cancel_camera_transition()
	view.soft_motion.enabled=false
	view.soft_motion.ids.clear()
	cancel_placement()
	dragging=false
	rotating=false
	dragging_blood=-1
	sim=gym_return.sim
	lab_tools.refresh_available()
	view.sim=sim
	gym_mode=false
	gym_tool={}
	gym_setup={}
	selected={}
	view.selected_id=-1
	view.drag_preview=Vector2.INF
	view.blood_faces.states.clear()
	view.blood_faces.cursor=0
	view.blood_faces.phase=""
	view.position=gym_return.position
	zoom_target=gym_return.zoom
	view.scale=Vector2.ONE*zoom_target
	set_playback_speed(gym_return.speed)
	paused=gym_return.paused
	auto_camera=gym_return.auto
	last_phase=""
	clock_accum=0.0
	gym_return={}
	refresh()
	show_menu()

func gym_place(p):
	synchronize_battle_worker()
	if gym_tool.is_empty() or (not gym_mode and not gym_tool.get("debug",false)) or sim.phase not in ["shop","battle"] or (sim.phase=="battle" and not paused): return
	var kind=gym_tool.kind
	if kind=="cell" and gym_tool.key!="__core" and not sim.available_cell_keys().has(gym_tool.key): return
	if kind in ["virus","source"] and not sim.available_virus_keys().has(gym_tool.key): return
	if kind=="cell" and gym_tool.key=="__core":
		var id=0
		for b in sim.blood: id=maxi(id,b.id+1)
		var index=sim.blood.size()
		sim.blood.append({"id":id,"p":p,"alive":true})
		for i in range(index):
			if sim.blood[i].alive and sim.blood[i].p.distance_to(p)<28: sim.blood_links.append({"a":i,"b":index,"rest":26.0})
	elif kind=="cell":
		var c=sim.make_cell(gym_tool.key,p)
		c.rank=gym_tool.rank
		c.hp*=c.rank
		c.max_hp=c.hp
		sim.cells.append(c)
	elif kind=="source":
		var lane=sim.infection_sources.size()
		sim.infection_sources.append(p)
		var entry={"type":gym_tool.key,"count":gym_tool.count,"lane":lane}
		sim.wave.append(entry)
		if sim.phase=="battle":
			var interval=sim.rng.randf_range(1.0,2.0)
			for i in range(entry.count): sim.spawn_queue.append({"type":entry.type,"lane":lane,"due":sim.elapsed+1.0+i*interval})
	elif kind=="virus":
		sim.spawn_virus({"type":gym_tool.key,"lane":0})
		var v=sim.viruses.back()
		v.p=p
		v.spawn_position=p
		v.exit=p
		v.emerging=false
	elif kind=="remove":
		var removed=false
		for c in sim.cells.duplicate():
			if sim.contains_cell(c,p,3):
				sim.cells.erase(c)
				removed=true
				break
		if not removed:
			for v in sim.viruses.duplicate():
				if v.p.distance_to(p)<18:
					sim.viruses.erase(v)
					removed=true
					break
		if not removed:
			for core in sim.blood:
				if core.alive and core.p.distance_to(p)<13:
					core.alive=false
					sim.record("blood_lost",{"id":core.id,"p":core.p})
					break
	if gym_tool.get("debug",false):
		gym_tool={}
		view.drag_preview=Vector2.INF
		lab_tools.debug_hint.text="Placed. Resume when ready."
	selected={}
	sim.rebuild_links()
	refresh()

func gym_run():
	if not gym_mode: return
	if lab_tools: lab_tools.hint.text="Test running. Pause to place objects; Reset setup to repeat."
	gym_tool={}
	view.drag_preview=Vector2.INF
	if sim.phase=="shop":
		gym_setup={"cells":sim.cells.duplicate(true),"blood":sim.blood.duplicate(true),"blood_links":sim.blood_links.duplicate(true),"viruses":sim.viruses.duplicate(true),"next_id":sim.next_id,"rng":sim.rng.state,"wave":sim.wave.duplicate(true),"sources":sim.infection_sources.duplicate(),"particles":sim.particles.duplicate(true)}
		var enemies=sim.viruses.duplicate(true)
		sim.begin_battle()
		sim.viruses=enemies
	paused=false
	clock_accum=0
	refresh()

func gym_reset_setup():
	synchronize_battle_worker()
	if not gym_mode: return
	if lab_tools: lab_tools.hint.text="Setup restored. Choose an object to place, or Run to repeat the test."
	sim.presentation_revision+=1
	view.diagnostics.tracks.clear()
	if not gym_setup.is_empty():
		sim.cells=gym_setup.cells.duplicate(true)
		sim.blood=gym_setup.blood.duplicate(true)
		sim.blood_links=gym_setup.blood_links.duplicate(true)
		sim.viruses=gym_setup.viruses.duplicate(true)
		sim.next_id=gym_setup.next_id
		sim.rng.state=gym_setup.rng
		sim.wave=gym_setup.wave.duplicate(true)
		sim.infection_sources=gym_setup.sources.duplicate()
	sim.phase="shop"
	sim.elapsed=0
	sim.spawn_queue=[]
	sim.particles=gym_setup.get("particles",[]).duplicate(true)
	sim.pending_cells=[]
	sim.battle_income=0
	sim.effects=[]
	sim.events=[]
	sim.blood_velocity={}
	sim.round_losses={"viruses":0,"core":0,"cells":0}
	paused=false
	selected={}
	gym_tool={}
	sim.rebuild_links()
	refresh()

func gym_clear():
	synchronize_battle_worker()
	if not gym_mode: return
	gym_setup={}
	sim.cells=[]
	sim.viruses=[]
	sim.wave=[]
	gym_reset_setup()

func gym_soft_motion_demo():
	if not gym_mode: return
	gym_clear()
	var single=sim.make_cell("tackle",Vector2(-180,-160))
	var mover=sim.make_cell("tackle",Vector2(-100,130))
	var friend=sim.make_cell("bond",Vector2(-150,130))
	sim.cells.append_array([single,mover,friend])
	sim.rebuild_links()
	view.soft_motion.ids=[single.id,mover.id,friend.id]
	view.soft_motion.states.clear()
	view.soft_motion.enabled=true
	lab_tools.soft_toggle.set_pressed_no_signal(true)
	set_zoom(1.35)
	lab_tools.hint.text="Single Tackle above, linked pair below. Drag, or Run to see towing. Toggle Soft motion to compare. Reset setup repeats."
	selected={}
	refresh()

func debug_replenish_core():
	synchronize_battle_worker()
	if browsing_from_main_menu() or sim.phase not in ["shop","battle"]: return
	var restored=0
	for i in range(sim.blood.size()):
		if not sim.blood[i].alive:
			sim.blood[i].alive=true
			sim.blood_velocity.erase(i)
			restored+=1
	lab_tools.debug_hint.text="Restored %d lost core cells." % restored
	refresh()

func gym_restore_core():
	synchronize_battle_worker()
	if not gym_mode: return
	sim.presentation_revision+=1
	paused=sim.phase=="battle"
	update_transport()
	var fresh=Simulation.new()
	cell_tuner.apply_to(fresh)
	fresh.reset(4242,12)
	sim.blood=fresh.blood.duplicate(true)
	sim.blood_links=fresh.blood_links.duplicate(true)
	sim.blood_velocity={}

func show_codex():
	var col=clear_modal("Codex","Discover the cells and viruses under the microscope.")
	button(col,"Cells · "+str(sim.available_cell_keys().size()),show_catalog)
	button(col,"Viruses · "+str(sim.available_virus_keys().size()),show_virus_catalog)
	button(col,"Back to main menu",func(): modal.hide())

func browsing_from_main_menu():
	return is_instance_valid(main_menu) and main_menu.visible

func show_catalog():
	var col=clear_modal("Cell atlas · %d cells" % sim.available_cell_keys().size(),"Explore immune cells, their abilities and elite forms.")
	modal_panel.position=Vector2(250,95)
	modal_panel.size=Vector2(940,720)
	var split=HSplitContainer.new()
	split.custom_minimum_size=Vector2(880,480)
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	col.add_child(split)
	var list=ItemList.new()
	list.custom_minimum_size=Vector2(310,470)
	list.fixed_icon_size=Vector2i(40,40)
	split.add_child(list)
	var text=RichTextLabel.new()
	catalogue_text=text
	text.bbcode_enabled=true
	text.custom_minimum_size=Vector2(520,470)
	text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(text)
	var keys=sim.available_cell_keys()
	for key in keys:
		list.add_item(sim.catalog[key].name,cell_icon(key))
	list.item_selected.connect(func(index): catalogue_key=keys[index]; text.text=description(keys[index],false))
	list.select(0)
	catalogue_key=keys[0]
	text.text=description(keys[0],false)
	if browsing_from_main_menu(): button(col,"Back to Codex",show_codex)
	else: button(col,"Back to the field",func(): modal.hide(); menu_open=false)

func description(key, elite=false):
	var d=sim.catalog[key]
	var hp=d.hp*3 if elite else d.hp
	var card={"key":key,"rank":3 if elite else 1}
	var r=sim.stat_of(card,"range")
	var speed=sim.stat_of(card,"speed")
	var interval=sim.stat_of(card,"interval")
	var title=("Elite " if elite else "")+d.name+(" · Experimental" if d.get("experimental",false) else "")
	var txt="[font_size=23][color=#34464c]"+title+"[/color][/font_size]\n"
	txt+="[color=#5b686a]"+d.category+"-cell  ·  "+("Reward" if d.tier==0 else "Level "+str(int(d.tier)))+"[/color]\n\n"
	txt+="Health  [b]"+str(hp)+"[/b]\n"
	if r>0: txt+="Range  [b]"+str(r)+"[/b]\n"
	if speed>0: txt+="Speed  [b]"+str(speed)+"[/b]\n"
	if interval>0: txt+="Interval  [b]"+str(interval)+" s[/b]\n"
	txt+="\n"+preload("res://scripts/ui/cell_facts.gd").ability(sim,key,3 if elite else 1)
	if key=="accelerator": txt+="\n[color=#975535]Provisional ability: the original effect is not yet known.[/color]"
	return txt

func cell_icon(key):
	return visuals.icon(key,sim.catalog[key])

func refresh():
	if hud_a and hud_a.is_node_ready(): hud_a.refresh_data()
	stats.text="%d/%d " % [sim.cells.size(),sim.capacity()]
	stats.tooltip_text="Immune cells / capacity"
	phase_panel.visible=not gym_mode and sim.phase!="battle"
	round_label.text="Round %d / %d" % [mini(sim.round_no+1,sim.target_rounds) if sim.phase=="recap" and results_stage=="forecast" else sim.round_no,sim.target_rounds]
	var display_wave=preview_wave if sim.phase=="recap" and not preview_wave.is_empty() else sim.wave
	incoming.text="[color=#fff6df][b]Infection[/b][/color]"
	for lane in range(3):
		var items=display_wave.filter(func(e): return e.lane==lane)
		if items.is_empty(): continue
		incoming.text+="\n[color=#663e4a]Source "+str(lane+1)+"[/color]"
		for entry in items:
			incoming.text+="\n[color=#fff7e7]"+virus_glyph(entry.type)+" ×"+str(entry.count)+"[/color]"
	layout_incoming.call_deferred()
	var is_shop=sim.phase=="shop"
	animate_dock(shopping_in_focus() and not shop_collapsed)
	shop_toggle.hide()
	update_transport()
	if sim.phase not in ["shop","battle"]:
		detail_panel.hide()
		term_panel.hide()
	elif not selected.is_empty() and sim.cells.has(selected) and selected.id==inspected_cell:
		show_cell_card(selected.key,selected)
	elif pending_offer.is_empty():
		detail_panel.hide()
		term_panel.hide()
	if selected.is_empty() or not sim.cells.has(selected):
		selected={}
		view.selected_id=-1
	else:
		view.selected_id=selected.id
	sell_button.disabled=selected.is_empty() or not is_shop
	dock_play.disabled=not is_shop or not sim.reward_choices.is_empty()
	start_button.disabled=launch_remaining>0 or sim.phase not in ["shop","battle"] or not sim.reward_choices.is_empty()
	xp_button.disabled=sim.money<3 or sim.tier>=5 or not is_shop
	xp_button.tooltip_text=xp_purchase_tooltip()
	xp_button.price_text="%d C" % int(sim.shop_rules.xp_price)
	xp_button.queue_redraw()
	refresh_button.disabled=sim.money<1 or not is_shop
	refresh_button.tooltip_text="Refresh offers · 1 Carbon"
	freeze_button.disabled=not is_shop
	freeze_button.set("glyph","❄" if not sim.frozen else "❄▣")
	freeze_button.queue_redraw()
	freeze_button.tooltip_text="Shop frozen. Click to unfreeze." if sim.frozen else "Keep offers for the next round · free"
	if not inspected_virus.is_empty() and inspected_virus.get("alive",false) and sim.viruses.has(inspected_virus):
		show_field_virus(inspected_virus)
	message.visible=is_shop
	message.text=sim.last_message
	var entries=[]
	for i in range(sim.offers.size()): entries.append({"key":sim.offers[i],"index":i,"reward":false})
	for i in range(sim.rewards.size()): entries.append({"key":sim.rewards[i],"index":i,"reward":true})
	var pages=maxi(1,int(ceil(entries.size()/6.0)))
	shop_page=clampi(shop_page,0,pages-1)
	for child in shop.get_children():
		shop.remove_child(child)
		child.queue_free()
	for n in range(shop_page*6,mini(entries.size(),shop_page*6+6)):
		var entry=entries[n]
		add_offer(entry.key,entry.index,entry.reward)
	previous_button.visible=pages>1
	next_button.visible=pages>1
	previous_button.disabled=shop_page==0
	next_button.disabled=shop_page==pages-1
	if not gym_mode and not sim.reward_choices.is_empty() and not modal.visible: show_reward()

func add_offer(key,index,reward):
	var d=sim.catalog[key]
	var card=OfferButton.new()
	card.game=self
	card.key=key
	card.index=index
	card.reward=reward
	card.category=d.category
	card.icon_texture=cell_icon(key)
	card.custom_minimum_size=Vector2(96,94)
	card.tooltip_text=d.name
	card.disabled=sim.phase!="shop"
	for c in sim.cells:
		if c.key==key and c.rank==2: card.elite_ready=true
	card.pressed.connect(func(): arm_offer(index,reward))
	card.mouse_entered.connect(func():
		beep(510,0.025,true)
		show_cell_card(key))
	card.mouse_exited.connect(func():
		if not selected.is_empty() and selected.id==inspected_cell: show_cell_card(selected.key,selected)
		elif pending_offer.is_empty():
			detail_panel.hide()
			term_panel.hide())
	shop.add_child(card)

func buy_offer(index,reward):
	var p=Vector2(180+(sim.cells.size()%4)*62,160+(sim.cells.size()/4)*49)
	if not selected.is_empty(): p=selected.p+Vector2(46,0)
	buy_offer_at(index,reward,p)

func sell_selected():
	if selected.is_empty(): return
	sim.sell(selected)
	selected={}
	changed()

func show_reward():
	var col=clear_modal("Elite cell!","Choose a reward. Collect it from the shop for free.")
	modal_panel.position=Vector2(355,156)
	modal_panel.size=Vector2(730,530)
	var choices=sim.reward_choices[0]
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",20)
	col.add_child(row)
	for i in range(2):
		var key=choices[i]
		var index=i
		var choice=VBoxContainer.new()
		choice.custom_minimum_size=Vector2(335,350)
		row.add_child(choice)
		var picture=TextureRect.new()
		picture.texture=cell_icon(key)
		picture.custom_minimum_size=Vector2(335,105)
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		choice.add_child(picture)
		var text=RichTextLabel.new()
		text.bbcode_enabled=true
		text.text=description(key)
		text.custom_minimum_size=Vector2(335,220)
		choice.add_child(text)
		button(choice,"Choose",func():
			sim.choose_reward(index)
			modal.hide()
			shop_page=int(floor((sim.offers.size()+sim.rewards.size()-1)/6.0))
			changed(),Vector2(335,40))

func start_battle():
	if gym_mode:
		gym_run()
		return
	if sim.phase!="shop" or not sim.reward_choices.is_empty() or launch_remaining>0: return
	paused=false
	sim.release_blood()
	cancel_placement()
	inspected_cell=-1
	inspected_virus={}
	if hud_a:
		hud_a.cell_key=""
		hud_a.virus_key=""
	save_run()
	auto_camera=true
	camera_phase=""
	battle_replay.start(sim)
	sim.begin_battle()
	set_automatic_zoom(camera_director.ZoomLevel.MEDIUM)
	launch_remaining=LAUNCH_SECONDS
	view.staging="launch"
	beep(420,0.16)
	dragging=false
	rotating=false
	refresh()

func xp_purchase_tooltip():
	if sim.tier>=5:return "Maximum shop level · Capacity %d" % sim.capacity()
	var goal=int(sim.rules.xp_thresholds[sim.tier-1])
	return "Buy 1 XP · %d Carbons\nEach new round grants +1 free XP\nLevel %d · XP %d / %d\nAt %d XP: level %d, capacity %d → %d immediately" % [int(sim.shop_rules.xp_price),sim.tier,sim.xp,goal,goal,sim.tier+1,sim.capacity(),sim.capacity()+3]

func changed():
	if sim.phase=="shop": sim.ensure_infection_sources_clear()
	sim.rebuild_links()
	if tutorial_guide: tutorial_guide.observe()
	refresh()
	save_run()

func _process(delta):
	view.new_hud=ui_new and not gym_mode
	menu_time+=delta
	if is_instance_valid(main_menu) and main_menu.visible:
		menu_tagline.position=Vector2(825+sin(menu_time*0.37)*35,550+sin(menu_time*0.65)*18)
		apply_menu_visibility()
		if not entering_game:
			advance_camera(delta)
			return
	elif hud_opacity<1.0:
		hud_opacity=1.0
		apply_menu_visibility()
	position_scanner()
	card_refresh_delay-=delta
	if card_refresh_delay<=0:
		card_refresh_delay=0.2
		if detail_panel.visible and not card_cell.is_empty() and sim.cells.has(card_cell):show_cell_card(card_cell.key,card_cell)
	advance_manual_camera(delta)
	advance_camera(delta)
	if not entering_game: advance_simulation(delta,SIMULATION_FRAME_BUDGET_US)
	if sim.phase!=last_phase:
		last_phase=sim.phase
		refresh()
		if sim.phase in ["recap","win","lose"]:
			results_pending=true
			results_delay=RESULTS_PAUSE
			results_stage="settling"
			view.staging="aftermath"
			modal.hide()
	advance_results(delta)
	if sim.phase=="battle":
		stats.text="%d/%d " % [sim.cells.size(),sim.capacity()]

func can_pan_camera():
	return camera_input_focused and sim.phase in ["shop","battle"] and not modal.visible and not browsing_from_main_menu() and not entering_game and launch_remaining<=0

func begin_camera_pan(screen):
	if not can_pan_camera() or not board_rect.has_point(screen) or dragging or rotating or dragging_blood>=0: return
	cancel_camera_transition()
	panning=true
	auto_camera=false
	pan_previous=screen

func advance_manual_camera(delta,direction=Vector2.INF):
	if not can_pan_camera():
		panning=false
		return
	var focus=get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit or focus==zoom_gauge: return
	if dragging or rotating or dragging_blood>=0 or zoom_gauge.dragging: return
	if direction==Vector2.INF:
		direction=Vector2(float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))-float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)),float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))-float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)))
	if direction.length_squared()>0:
		cancel_camera_transition()
		auto_camera=false
		view.position+=direction.limit_length(1.0)*delta*280
		if delta>0 and tutorial_guide: tutorial_guide.complete("pan")

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		panning=false
		camera_input_focused=false
		if is_instance_valid(zoom_gauge): zoom_gauge.dragging=false
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN: camera_input_focused=true

func can_edit_field_objects():
	return sim.phase=="shop" or (gym_mode and sim.phase=="battle" and paused)

func _input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and gym_mode and not gym_tool.is_empty():
		gym_tool={}
		view.drag_preview=Vector2.INF
		panning=false
		if lab_tools: lab_tools.hint.text="Placement cancelled. Drag objects to reposition; double-click to inspect."
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed:
		panning=false
	if event is InputEventMouseMotion and panning:
		if can_pan_camera():
			if event.position.distance_to(pan_previous)>1 and tutorial_guide:tutorial_guide.complete("pan")
			view.position+=event.position-pan_previous
			pan_previous=event.position
			get_viewport().set_input_as_handled()
		else: panning=false
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		sim.release_blood()
		dragging_virus={}
	if event is InputEventKey and event.pressed:
		if (event.physical_keycode==KEY_T or (event.physical_keycode==0 and event.keycode==KEY_T)) and event.shift_pressed and not event.echo:
			cell_tuner.toggle()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_ESCAPE and modal.visible and is_instance_valid(modal_panel) and modal_panel.get_meta("cell_tuner",false):
			modal.hide()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_F3:
			lab_tools.debug_panel.visible=not lab_tools.debug_panel.visible
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_ESCAPE:
			if gym_mode or not gym_tool.is_empty():
				gym_tool={}
				if lab_tools: lab_tools.hint.text="Placement cancelled. Choose an object to place, or run the test."
				view.drag_preview=Vector2.INF
				get_viewport().set_input_as_handled()
				return
			if launch_remaining>0: return
			if is_instance_valid(main_menu) and main_menu.visible:
				if modal.visible: modal.hide()
				elif not entering_game: enter_microscope(func(): pass)
				get_viewport().set_input_as_handled()
				return
			get_viewport().set_input_as_handled()
			if not pending_offer.is_empty():
				cancel_placement()
				refresh()
				return
			if sim.phase in ["recap","win","lose"] or not sim.reward_choices.is_empty(): return
			if modal.visible: modal.hide(); menu_open=false
			else: show_menu()

func _unhandled_input(event):
	if (modal.visible and not (ui_new and results_stage=="forecast")) or launch_remaining>0: return
	if event is InputEventMouseButton:
		var screen=event.position
		if event.pressed and board_rect.has_point(screen) and zoom_gauge.has_focus():
			zoom_gauge.release_focus()
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed: begin_camera_pan(screen)
			else: panning=false
		if not board_rect.has_point(screen) and event.pressed: return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			var factor=1.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.1
			set_zoom(zoom_target*factor)
		if event.button_index==MOUSE_BUTTON_LEFT:
			var world=view.get_global_transform().affine_inverse()*screen
			if event.pressed:
				if cell_tuner.enabled and not browsing_from_main_menu() and not entering_game:
					cell_tuner.inspect_at(world)
					return
				if not gym_tool.is_empty():
					gym_place(world)
					return
				if not pending_offer.is_empty() and sim.phase=="shop":
					buy_offer_at(pending_offer.index,pending_offer.reward,world)
					return
				if ui_new and not gym_mode and event.double_click and hud_a.source_click(world): return
				if can_edit_field_objects() and not selected.is_empty():
					var handle=selected.p+Vector2.RIGHT.rotated(selected.angle)*62
					if world.distance_to(handle)<14:
						rotating=true
						return
				inspected_virus={}
				inspected_cell=-1
				detail_panel.hide()
				term_panel.hide()
				selected={}
				if ui_new and not gym_mode: hud_a.cell_key=""
				for c in sim.cells:
					if c.alive and sim.contains_cell(c,world,6):
						selected=c
				if not selected.is_empty():
					if event.double_click: inspected_cell=selected.id
					dragging=can_edit_field_objects()
					if dragging: sim.proteins.pickup(sim,selected)
					mouse_offset=selected.p-world
				elif can_edit_field_objects():
					for i in range(sim.blood.size()):
						if sim.blood[i].alive and sim.blood[i].p.distance_to(world)<16:
							dragging_blood=i
							break
				if selected.is_empty() and dragging_blood<0 and gym_mode and can_edit_field_objects() and not event.double_click:
					for virus in sim.viruses:
						if virus.alive and virus.p.distance_to(world)<20:
							dragging_virus=virus
							mouse_offset=virus.p-world
							break
				if selected.is_empty() and event.double_click:
					for virus in sim.viruses:
						if virus.alive and virus.p.distance_to(world)<20:
							inspected_virus=virus
							break
				refresh()
			else:
				if dragging and not selected.is_empty() and not gym_mode:
					for c in sim.cells.duplicate():
						if c.id!=selected.id and c.p.distance_to(selected.p)<35 and sim.compatible(c,selected):
							if sim.merge(c,selected):
								if sim.cells.has(c): selected=c
								break
					changed()
				if rotating or dragging_blood>=0: changed()
				dragging=false
				rotating=false
				dragging_blood=-1
				dragging_virus={}
	if event is InputEventMouseMotion:
		var world=view.get_global_transform().affine_inverse()*event.position
		if not pending_offer.is_empty() or not gym_tool.is_empty(): view.drag_preview=world
		if rotating and not selected.is_empty():
			selected.angle=(world-selected.p).angle()
		elif dragging and not selected.is_empty():
			sim.proteins.drag(sim,selected,(world+mouse_offset).clamp(Vector2(-590,-345),Vector2(590,325)))
			sim.rebuild_links()
		elif not dragging_virus.is_empty():
			dragging_virus.p=world+mouse_offset
			dragging_virus.spawn_position=dragging_virus.p
			var body=sim.physics.state(dragging_virus)
			body.v=Vector2.ZERO
			body.w=0.0
		elif dragging_blood>=0:
			sim.move_blood(dragging_blood,world)

func save_run():
	if gym_mode or sim.phase!="shop": return
	var data=preload("res://scripts/preparation_save.gd").capture(sim)
	if tutorial_guide:
		tutorial_guide.observe()
		data["tutorial"]=tutorial_guide.capture()
	var file=FileAccess.open(save_path,FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(data,"",true,true))

func show_save_error(message):
	var col=clear_modal("Preparation could not be loaded",message+" Your saved file has not been changed.")
	button(col,"Keep current game",func(): modal.hide(),Vector2(420,44))
	button(col,"Choose a new run",show_run_setup,Vector2(420,44))

func load_run():
	synchronize_battle_worker()
	var data=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is Dictionary and data.get("version",0)==2:
		var codec=preload("res://scripts/preparation_save.gd")
		var checked=codec.inspect(data,sim)
		if checked.has("error"):
			show_save_error(checked.error)
			return
		codec.restore(sim,checked)
		if tutorial_guide:
			var progress=data.get("tutorial",{})
			if int(settings.get_value("tutorial","seed",-1))==sim.seed_value:progress=settings.get_value("tutorial","progress",progress)
			tutorial_guide.restore(progress)
		launch_remaining=0.0
		results_pending=false
		results_stage=""
		results_delay=0.0
		view.staging=""
		view.warning_wave=[]
		view.warning_sources=[]
		lab_tools.refresh_available()
		center_preparation_camera()
		selected={}
		modal.hide()
		menu_open=false
		last_phase=""
		refresh()
		return
	if not data is Dictionary or data.get("version",0)!=1:
		show_save_error("Unsupported or unreadable save version.")
		return
	for field in ["seed","rounds","round","money","tier","xp","frozen","next_id","cells","blood","offers","rewards","choices","rng_state"]:
		if not data.has(field):
			show_save_error("The legacy preparation is incomplete.")
			return
	for c in data.cells:
		if not c is Dictionary or not sim.catalog.has(c.get("key","")):
			show_save_error("The legacy save contains an unknown cell.")
			return
	launch_remaining=0.0
	view.staging=""
	view.warning_wave=[]
	view.warning_sources=[]
	results_pending=false
	results_stage=""
	results_delay=0.0
	sim.training_mode=clampi(int(data.get("training_mode",-1)),-1,3)
	sim.experimental=bool(data.get("experimental",false))
	sim.reset(int(data.seed),int(data.rounds))
	lab_tools.refresh_available()
	sim.round_no=int(data.round)
	sim.money=int(data.money)
	sim.max_funds=int(data.get("max_funds",mini(sim.round_no+3,10)))
	sim.selected_rewards=data.get("selected_rewards",data.get("rewards",[])).duplicate()
	sim.tier=int(data.tier)
	sim.xp=int(data.xp)
	sim.frozen=data.frozen
	sim.next_id=int(data.next_id)
	sim.cells=data.cells
	for c in sim.cells:
		c.p=Vector2(c.p[0],c.p[1])
		c.start=c.p
		var previous=float(data.get("tuning_hp_bases",{}).get(c.key,sim.base_catalog[c.key].hp))
		var change=(float(sim.catalog[c.key].hp)-previous)*int(c.get("copies",c.rank))
		c.max_hp=maxf(1,c.max_hp+change)
		c.hp=maxf(0.1,c.hp+change)
	sim.blood=data.blood
	for b in sim.blood: b.p=Vector2(b.p[0],b.p[1])
	if data.has("blood_links"): sim.blood_links=data.blood_links
	else: sim.rebuild_blood_links()
	sim.offers=data.offers
	sim.rewards=data.rewards
	sim.particles=[]
	for p in data.get("setup_particles",[]):
		sim.particles.append({"kind":"tag","p":Vector2(p.p[0],p.p[1]),"v":Vector2.ZERO,"life":8.0,"r":5.0,"owner":p.owner,"setup":true})
	sim.reward_choices=data.choices
	sim.rng.state=int(data.rng_state)
	sim.make_wave()
	if data.get("infection_layout",0)==2 and data.has("infection_sources") and data.has("source_center"):
		sim.infection_sources=data.infection_sources.map(func(p): return Vector2(p[0],p[1]))
		sim.source_center=Vector2(data.source_center[0],data.source_center[1])
	sim.ensure_infection_sources_clear()
	sim.rebuild_links()
	center_preparation_camera()
	selected={}
	modal.hide()
	menu_open=false
	last_phase=""
	refresh()

func beep(frequency,length,frequent=false):
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	var buffer=PackedByteArray()
	buffer.resize(int(length*22050)*2)
	for i in range(buffer.size()/2):
		var sample=sin(i*frequency*TAU/22050)*0.12*(1-float(i)/(buffer.size()/2))
		buffer.encode_s16(i*2,int(sample*32767))
	stream.data=buffer
	audio.stream=stream
	audio.volume_db=linear_to_db(maxf(0.0001,volumes[0]*volumes[3 if frequent else 2]))
	if DisplayServer.get_name()!="headless": audio.play()

func make_ambient():
	ambient=AudioStreamPlayer.new()
	add_child(ambient)
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin=0
	stream.loop_end=22050*8
	var buffer=PackedByteArray()
	buffer.resize(stream.loop_end*2)
	for i in range(stream.loop_end):
		var t=float(i)/22050.0
		var sample=(sin(t*110*TAU)*0.035+sin(t*165*TAU)*0.022+sin(t*220*TAU)*0.013)*(0.7+0.3*sin(t*TAU/8))
		buffer.encode_s16(i*2,int(sample*32767))
	stream.data=buffer
	ambient.stream=stream
	ambient.volume_db=linear_to_db(maxf(0.0001,volumes[0]*volumes[1]))
	if DisplayServer.get_name()!="headless": ambient.play()





func buy_offer_at(index,reward,p):
	var id_before=sim.next_id
	if sim.purchase(index,p.clamp(Vector2(-590,-345),Vector2(590,325)),reward):
		selected={}
		for c in sim.cells:
			if c.id==id_before: selected=c
		beep(630,0.08)
	else: beep(190,0.07)
	cancel_placement()
	changed()

func arm_offer(index,reward):
	var source=sim.rewards if reward else sim.offers
	if index<0 or index>=source.size(): return
	pending_offer={"index":index,"reward":reward,"key":source[index]}
	view.preview_offer_key=source[index]
	view.preview_offer_reward=reward
	show_cell_card(source[index])
	sim.last_message="Drag onto the field or click to place. Esc to cancel."
	message.text=sim.last_message

func cancel_placement():
	pending_offer={}
	if view:
		view.drag_preview=Vector2.INF
		view.preview_offer_key=""

func toggle_shop():
	shop_collapsed=not shop_collapsed
	refresh()

# Sets a discrete automatic target, leaving the player's preferred zoom intact.
# advance_camera performs the same smooth interpolation used for manual input.
func set_automatic_zoom(level: int) -> bool:
	if browsing_from_main_menu() or entering_game or sim.phase not in ["shop","battle"]:return false
	var value=camera_director.automatic_zoom(level)
	if value==null: return false
	if level==camera_director.ZoomLevel.WIDE:
		if not overview:overview_focus=(board_rect.get_center()-(view.position-core_shake_offset))/view.scale.x
		overview=true
		camera_return_target=Vector2.INF
	elif overview:
		overview=false
		camera_return_target=overview_focus
	zoom_target=value
	update_zoom()
	return true

func set_zoom(value):
	if browsing_from_main_menu() or entering_game: return
	if tutorial_guide and not is_equal_approx(camera_requested,clampf(value,0.45,1.5)):tutorial_guide.complete("zoom")
	cancel_camera_transition()
	camera_phase="warning" if view.staging=="warning" else sim.phase
	camera_requested=clampf(value,0.45,1.5)
	zoom_target=camera_requested
	update_zoom()

func camera_safe_rect():
	var safe=Rect2(210,100,1090,650 if sim.phase=="shop" else 680)
	if detail_panel.visible:
		if detail_panel.position.x<720: safe.position.x=550; safe.size.x=750
		else: safe.size.x=760
	if view.staging=="warning": safe=Rect2(550,110,750,630)
	return safe

func cancel_camera_transition():
	overview=false
	camera_return_target=Vector2.INF

func focus_shopping():
	if sim.phase!="shop" or browsing_from_main_menu():return
	cancel_camera_transition()
	auto_camera=false
	camera_requested=1.5
	zoom_target=1.5
	camera_return_target=Vector2.ZERO

func shopping_in_focus():
	return sim.phase=="shop" and launch_remaining<=0 and not gym_mode

func center_preparation_camera(initial_zoom=-1.0):
	cancel_camera_transition()
	# One-shot framing: preparation never follows cells after control is released.
	var center=Vector2.ZERO
	var count=0
	for core in sim.blood:
		if core.alive:
			center+=core.p
			count+=1
	if count>0: center/=float(count)
	core_shake_offset=Vector2.ZERO
	panning=false
	auto_camera=false
	# Every preparation entry must start at a purchasable magnification.
	if initial_zoom>0 or not gym_mode:
		view.scale=Vector2.ONE*(initial_zoom if initial_zoom>0 else camera_director.automatic_zoom(camera_director.ZoomLevel.CLOSE))
	zoom_target=view.scale.x
	camera_requested=zoom_target
	view.position=board_rect.get_center()-center*view.scale.x
	camera_optics.update_focus(center,zoom_target,sim.phase=="shop",false)

func advance_camera(delta):
	view.position-=core_shake_offset
	core_shake_offset=Vector2.ZERO
	var follow=auto_camera and not panning and not browsing_from_main_menu() and not entering_game
	var phase="warning" if view.staging=="warning" else sim.phase
	if phase!=camera_phase:
		camera_phase=phase
		if phase in ["recap","win","lose"]:
			cancel_camera_transition()
			zoom_target=view.scale.x
	if overview and not browsing_from_main_menu():
		view.position=view.position.lerp(board_rect.get_center(),1.0-exp(-delta*5.0))
	elif camera_return_target!=Vector2.INF:
		var destination=board_rect.get_center()-camera_return_target*zoom_target
		view.position=view.position.lerp(destination,1.0-exp(-delta*5.0))
		if view.position.distance_to(destination)<0.1:camera_return_target=Vector2.INF
	elif follow and phase=="warning":
		var framing=camera_director.forecast_frame(sim,preview_wave,preview_sources,camera_safe_rect(),camera_requested,preview_emitters)
		if not framing.is_empty():
			zoom_target=framing.zoom
			var target=camera_safe_rect().get_center()-framing.focus*zoom_target
			view.position=view.position.lerp(target,1.0-exp(-delta*5.0))
	elif follow and phase=="battle":
		var framing=camera_director.frame(sim,phase,camera_safe_rect(),camera_requested)
		view.position=camera_director.follow_position(view.position,view.scale.x,camera_safe_rect(),framing,delta)

	var value=lerpf(view.scale.x,zoom_target,1.0-exp(-delta/0.065))
	if absf(value-zoom_target)<0.0001: value=zoom_target
	view.scale=Vector2.ONE*value
	var field_center=(board_rect.get_center()-view.position)/maxf(value,0.01)
	camera_optics.update_focus(field_center,value,sim.phase in ["shop","battle"] and view.staging!="warning",sim.phase=="shop" and not pending_offer.is_empty())
	if not ui_new:animate_dock(shopping_in_focus() and not shop_collapsed)
	focus_cells_button.visible=sim.phase=="shop" and not shopping_in_focus() and not gym_mode and not browsing_from_main_menu() and not entering_game
	var optical_strength=camera_optics.update_optics(value,delta,optical_intensity*refocus_intensity,not browsing_from_main_menu() and not entering_game)
	refocus_layer.visible=optical_strength>0.001
	refocus_layer.material.set_shader_parameter("strength",optical_strength)
	advance_visor(delta)
	water_time+=delta*background_motion
	view.optical_intensity=optical_intensity
	view.flash_intensity=flash_intensity
	view.microscope_effects.intensity=flash_intensity
	view.reactions.intensity=flash_intensity
	background_material.set_shader_parameter("optical_intensity",optical_intensity)
	background_material.set_shader_parameter("camera_offset",(Vector2(720,450)-view.position)/maxf(value,0.01))
	ui.get_node("MicroscopeVignette").material.set_shader_parameter("optical_intensity",optical_intensity)
	background_material.set_shader_parameter("camera_zoom",value)
	background_material.set_shader_parameter("flow_time",water_time)
	var feedback_paused=(paused and sim.phase=="battle") or (modal.visible and is_instance_valid(modal_panel) and modal_panel.get_meta("pause_for_settings",false))
	view.water_paused=feedback_paused or browsing_from_main_menu() or entering_game
	core_feedback.update(sim,0.0 if feedback_paused else delta)
	var feedback_visible=not browsing_from_main_menu() and not entering_game and sim.phase!="shop"
	if feedback_visible:
		core_shake_offset=core_feedback.offset()*flash_intensity
		view.position+=core_shake_offset
	ui.get_node("MicroscopeVignette").material.set_shader_parameter("bleeding",core_feedback.bleeding*flash_intensity if feedback_visible else 0.0)
	update_zoom()

func advance_visor(delta):
	var lens=ui.get_node("MicroscopeVignette").material
	var menu=browsing_from_main_menu()
	lens.set_shader_parameter("visibility",hud_opacity if entering_game else (0.0 if menu else 1.0))
	if menu or entering_game: return
	var state=camera_optics.visor_state(view.scale.x)
	lens.set_shader_parameter("forecast",false)
	var target=state.radius
	visor_radius=lerpf(visor_radius,minf(target,1.2),1.0-exp(-delta*3.5))
	lens.set_shader_parameter("radius",visor_radius)
	visor_preparation=lerpf(visor_preparation,state.rim,1.0-exp(-delta*5.0))
	lens.set_shader_parameter("preparation",visor_preparation)

func update_zoom():
	if zoom_gauge: zoom_gauge.queue_redraw()

func set_playback_speed(value):
	if value not in [1,2,5]: return
	paused=false
	playback_speed=value
	if battle_worker!=null:battle_worker.set_playback_speed(value)
	view.playback_speed=value
	update_transport()

func update_transport():
	for b in speed_buttons:
		b.active=(b.mode==0 if paused else b.mode==playback_speed)
		b.disabled=launch_remaining>0 or sim.phase not in ["shop","battle"] or (sim.phase=="shop" and (b.mode==0 or not sim.reward_choices.is_empty()))
		b.queue_redraw()

func animate_dock(open):
	if dock_open==open: return
	dock_open=open
	if dock_tween: dock_tween.kill()
	dock.show()
	dock_tween=create_tween()
	dock_tween.tween_property(dock,"position:y",0.0 if open else 180.0,0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not open: dock_tween.tween_callback(dock.hide)

func position_scanner():
	if not inspected_virus.is_empty() and (not inspected_virus.get("alive",false) or not sim.viruses.has(inspected_virus)):
		inspected_virus={}
		detail_panel.hide()
	if not scanner or not detail_panel.visible: return
	var anchor=card_anchor
	if not inspected_virus.is_empty(): anchor=view.to_global(inspected_virus.p)
	if not card_cell.is_empty() and sim.cells.has(card_cell):
		anchor=view.to_global(card_cell.p)
	var right=anchor.x<720
	var x=anchor.x+65 if right else anchor.x-65-detail_panel.size.x
	detail_panel.position=Vector2(clampf(x,216,1350-detail_panel.size.x),clampf(anchor.y-detail_panel.size.y*0.5,70,maxf(70,710-detail_panel.size.y)))
	term_panel.hide()
	scanner.anchor=anchor
	scanner.queue_redraw()

# The worker owns combat state while active. UI changes synchronize first.
func create_battle_worker():
	return BattleWorker.new()

func begin_battle_worker() -> bool:
	battle_worker_fps_cap=Engine.max_fps
	battle_worker=create_battle_worker()
	battle_worker.set_playback_speed(playback_speed)
	battle_worker_sim=sim
	var result=battle_worker.start(sim,clock_accum)
	if result!=OK:
		battle_worker=null;battle_worker_sim=null
		return false
	clock_accum=0.0
	return true

func rebind_worker_selection():
	if not selected.is_empty():selected=sim.cell_by_id(selected.get("id",-1))
	if not card_cell.is_empty():card_cell=sim.cell_by_id(card_cell.get("id",-1))
	if not inspected_virus.is_empty():inspected_virus=sim.endpoint_by_id(inspected_virus.get("id",-1))

func read_battle_worker():
	if battle_worker==null:return
	var state=battle_worker.read()
	var frame=state.view
	if not frame.is_empty():
		for key in BattleWorker.VIEW_FIELDS:sim.set(key,frame[key])
		for key in BattleWorker.SCALARS:sim.set(key,frame[key])
		sim.physics.states=frame.physics_states
		rebind_worker_selection()
	sim.events.append_array(state.events)
	if sim.events.size()>12000:sim.events=sim.events.slice(sim.events.size()-12000)
	if state.done:
		var final=state.final
		final.fields.events=sim.events.duplicate(true)
		WorkerSnapshot.restore(sim,final)
		# Worker and UI have separate Web physics material tables.
		sim.physics.web_materials_dirty=true
		rebind_worker_selection()
		if not battle_replay.recording.is_empty() and not gym_mode:
			battle_replay.recording.ticks+=int(final.ticks)
			if sim.phase!="battle" and int(final.ticks)>0:
				battle_replay.recording.ticks-=1
				battle_replay.tick(sim)
				var replay_file=FileAccess.open(save_path+".replay",FileAccess.WRITE)
				if replay_file:replay_file.store_string(JSON.stringify(battle_replay.last,"",true,true))
		clock_accum=0.0 if sim.phase!="battle" else float(final.credit)
		clock_phase=sim.phase;clock_revision=sim.presentation_revision
		battle_worker.finish();battle_worker=null;battle_worker_sim=null
		Engine.max_fps=battle_worker_fps_cap
	elif not frame.is_empty() and frame.phase!="battle":
		# Wait for the authoritative final state before processing phase changes.
		battle_worker.finish()
		read_battle_worker()

func synchronize_battle_worker():
	if battle_worker==null:return
	assert(battle_worker_sim==sim)
	battle_worker.stop()
	battle_worker.finish()
	read_battle_worker()

func _exit_tree():
	synchronize_battle_worker()

func advance_threaded_battle(delta) -> bool:
	if not OS.has_feature("web") or not ClassDB.class_exists("CoreKernel"):return false
	if battle_worker!=null and battle_worker_sim!=sim:
		push_error("Battle simulation changed without synchronization")
		return true
	if sim.phase!="battle":
		if battle_worker!=null:synchronize_battle_worker()
		return false
	if (modal.visible and is_instance_valid(modal_panel) and modal_panel.get_meta("pause_for_settings",false)) or paused:
		synchronize_battle_worker()
		return true
	delta=maxf(0.0,delta)
	if launch_remaining>0:
		var consumed=minf(delta,launch_remaining)
		launch_remaining=maxf(0,launch_remaining-consumed);delta-=consumed
		if launch_remaining==0:
			view.staging=""
			update_transport()
		else:return true
	if battle_worker==null and not begin_battle_worker():return false
	# A temporary rendering ceiling leaves enough CPU for the fixed-step solver.
	Engine.max_fps=32 if playback_speed==5 else battle_worker_fps_cap
	read_battle_worker()
	if battle_worker!=null:
		battle_worker.add_time(delta*playback_speed)
		clock_accum=battle_worker.debt()
	return true

func advance_simulation(delta,budget_us=0):
	if clock_sim!=sim or clock_phase!=sim.phase or clock_revision!=sim.presentation_revision:
		if battle_worker!=null:synchronize_battle_worker()
		clock_accum=0.0
		clock_sim=sim;clock_phase=sim.phase;clock_revision=sim.presentation_revision
	if advance_threaded_battle(delta):return
	# Never carry a partial tick or catch-up debt into another run, Gym setup or phase.
	if clock_sim!=sim or clock_phase!=sim.phase or clock_revision!=sim.presentation_revision:
		clock_accum=0.0
		clock_sim=sim
		clock_phase=sim.phase
		clock_revision=sim.presentation_revision
	if modal.visible and is_instance_valid(modal_panel) and modal_panel.get_meta("pause_for_settings",false): return
	if paused and sim.phase=="battle": return
	delta=maxf(0.0,delta)
	if launch_remaining>0:
		var consumed=minf(delta,launch_remaining)
		launch_remaining=maxf(0,launch_remaining-consumed)
		delta-=consumed
		if launch_remaining==0:
			view.staging=""
			update_transport()
		else: return
	# Speed changes how many identical ticks run, never the duration of a tick.
	# Keep debt after a slow frame; a bounded catch-up budget avoids locking the UI.
	clock_accum+=delta*(playback_speed if sim.phase=="battle" else 1)
	var steps=0
	var started=Time.get_ticks_usec()
	while clock_accum+0.000000001>=SIMULATION_STEP and steps<MAX_SIMULATION_STEPS_PER_FRAME:
		var was_recording=not battle_replay.recording.is_empty() and sim.phase=="battle" and not gym_mode
		sim.update(SIMULATION_STEP)
		if was_recording:
			battle_replay.tick(sim)
			if battle_replay.recording.is_empty():
				var replay_file=FileAccess.open(save_path+".replay",FileAccess.WRITE)
				if replay_file: replay_file.store_string(JSON.stringify(battle_replay.last,"",true,true))
		clock_accum=maxf(0,clock_accum-SIMULATION_STEP)
		steps+=1
		if sim.phase!=clock_phase:
			clock_accum=0.0
			clock_phase=sim.phase
			break
		# Finish a whole deterministic tick, then yield to rendering/input.
		# Debt is retained; slower devices must not freeze trying to catch up.
		if budget_us>0 and Time.get_ticks_usec()-started>=budget_us: break

func cell_fact_lines(c):
	return preload("res://scripts/ui/cell_facts.gd").lines(sim,c)

func show_cell_card(key,c={}):
	if ui_new and not gym_mode and hud_a: hud_a.select_cell(key,c)
	detail_icon.show()
	detail_virus.hide()
	if sim.phase not in ["shop","battle"]: return
	detail_key=key
	card_cell=c
	card_anchor=get_viewport().get_mouse_position()
	detail_panel.show()
	detail_icon.texture=cell_icon(key)
	detail_panel.size.y=0
	term_panel.size.y=0
	detail.text=description(key,c.get("rank",1)==3)
	if not c.is_empty():
		detail.text=detail.text.replace("Health  [b]","Base HP  [b]").replace("Range  [b]","Base range  [b]")
	sell_button.visible=not c.is_empty() and sim.phase=="shop"
	if not c.is_empty():
		detail.text+="\n[b]Rank: "+str(c.rank)+"/3[/b]"
		sell_button.text="Sell · "+str(c.sale)
		detail.text+="\n"+"\n".join(cell_fact_lines(c))
	var behavior=sim.catalog[key].behavior
	term_panel.show()
	var term="B-Cell" if sim.catalog[key].category=="B" else "T-Cell"
	var explanation="An immune cell category. Contributes to Resonant Wall and Cannon bonuses." if term=="B-Cell" else "An immune cell category. Tags increase its virus detection range."
	if behavior=="bond":
		term="Bonds / Connected"
		explanation="Physical links to nearby immune cells. Connected means the entire network joined by bonds."
	elif key in ["tag_dropper","tag_sprayer"]:
		term="Tag Protein"
		explanation="Stops a virus for 1 second and doubles the range at which T-cells detect it."
	elif key in ["generator","zapper"]:
		term="Electric Charge"
		explanation="Electricity travels through immune cells, proteins and viruses."
	term_text.text="[b]"+term+"[/b]\n"+explanation
	detail.text+="\n\n[color=#537a83][b]"+term+"[/b] · "+explanation+"[/color]"
	position_scanner.call_deferred()

func show_field_virus(virus):
	inspected_virus=virus
	card_cell={}
	detail_key=""
	detail_icon.hide()
	detail_virus.kind=virus.type
	detail_virus.show()
	detail.text="[b]"+virus.type.capitalize()+" Virus[/b]\n\n"+virus_description(virus.type)+"\n\nCurrent HP: "+str(snappedf(virus.hp,0.1))
	sell_button.hide()
	term_panel.hide()
	detail_panel.show()
	detail_panel.size.y=0
	position_scanner.call_deferred()

func virus_glyph(key):
	return {"basic":"✹","wave":"≈","jumper":"↟","hungry":"●","swarmer":"✣","seeker":"♟","avoider":"◇"}.get(key,"●")

func advance_results(delta):
	if not results_pending: return
	# Damage has stopped; only transient visuals finish before the results pause.
	for particle in sim.particles:
		particle.life-=delta
		particle.p+=particle.v*delta
	sim.particles=sim.particles.filter(func(p): return p.life>0 and p.kind=="bullet")
	if not sim.effects.is_empty() or not sim.particles.is_empty() or view.has_transient_effects(): return
	results_delay-=delta
	if results_delay>0: return
	results_pending=false
	show_infection_results()

func show_infection_results():
	results_stage="losses"
	var losses=sim.round_losses
	var text="Viral cells destroyed: %d" % losses.viruses
	if losses.core>0: text+="\nCore cells lost: %d" % losses.core
	text+="\nImmune cells lost: %d" % losses.cells
	if sim.phase=="recap": text+="\n\nNext preparation budget: %d Carbons\nAvailable when preparation begins." % sim.next_budget()
	if not sim.rewards.is_empty(): text+="\nFree cells available: %d" % sim.rewards.size()
	var col=clear_modal("Infection phase complete",text)
	modal_panel.set_meta("field_report",true)
	modal_panel.size.x=430
	shade.color=Color(0,0,0,0)
	button(col,"OK",func():
		if sim.phase=="recap": show_recap()
		else: show_run_result())

func show_run_result():
	results_stage="finished"
	var col=clear_modal("Defense successful!" if sim.phase=="win" else "No core cells left",("You survived %d rounds." if sim.phase=="win" else "You reached round %d.") % sim.round_no)
	button(col,"New run",func():new_run(sim.target_rounds))
	button(col,"Main menu",show_menu)

func show_recap():
	results_stage="forecast"
	var next_sim=Simulation.new()
	cell_tuner.apply_to(next_sim)
	next_sim.training_mode=sim.training_mode
	next_sim.experimental=sim.experimental
	next_sim.reset(sim.seed_value,sim.target_rounds)
	next_sim.round_no=sim.round_no+1
	next_sim.blood=sim.blood.duplicate(true)
	next_sim.cells=sim.cells.filter(func(c): return not c.get("temporary",false)).duplicate(true)
	for c in next_sim.cells:
		c.p=c.start
		c.angle=c.start_angle
		c.alive=true
	next_sim.make_wave()
	preview_wave=next_sim.wave.duplicate(true)
	preview_sources=next_sim.infection_sources.duplicate()
	preview_emitters=next_sim.source_emitters.duplicate(true)
	preview_center=next_sim.source_center
	camera_warning_sources=[]
	var most_growth=-1
	var selected_lane=0
	for lane in range(preview_sources.size()):
		var growth=0
		for entry in preview_wave:
			if entry.lane==lane: growth+=entry.count
		for entry in sim.wave:
			if entry.lane==lane: growth-=entry.count
		if growth>most_growth: most_growth=growth; selected_lane=lane
	if not preview_sources.is_empty(): camera_warning_sources=[preview_sources[selected_lane]]
	auto_camera=true
	panning=false
	camera_requested=zoom_target
	view.warning_wave=preview_wave
	view.warning_sources=preview_sources
	view.warning_emitters=preview_emitters
	view.staging="warning"
	view.warning_time=0.0
	var changes=""
	for lane in range(3):
		var types=[]
		for entry in sim.wave+preview_wave:
			if entry.lane==lane and entry.type not in types: types.append(entry.type)
		for type in types:
			var before=0
			var after=0
			for entry in sim.wave:
				if entry.lane==lane and entry.type==type: before+=entry.count
			for entry in preview_wave:
				if entry.lane==lane and entry.type==type: after+=entry.count
			if before!=after:
				changes+="Source %d · %s: %d to %d%s\n" % [lane+1,type.capitalize(),before,after," (new)" if before==0 else ""]
	if changes.is_empty(): changes="The infection lineup is unchanged.\n"
	var kinds=[]
	for entry in preview_wave:
		if entry.type not in kinds: kinds.append(entry.type)
	for kind in kinds:
		changes+="\n"+kind.capitalize()+": "+wave_trait(kind)+"\n"
	changes+="\nPreparation Carbons: %d" % sim.next_budget()
	var col=clear_modal("Infection · %d" % (sim.round_no+1),changes)
	modal_panel.set_meta("field_report",true)
	modal_panel.size.x=440
	showing_recap=true
	shade.color=Color(0,0,0,0)
	button(col,"OK",advance_recap)
	if hud_a: hud_a.build_forecast()
	refresh()

func advance_recap():
	results_stage=""
	if sim.phase!="recap": return
	auto_camera=true
	camera_phase=""
	sim.next_round()
	if not preview_sources.is_empty():
		sim.infection_sources=preview_sources.duplicate()
		sim.source_center=preview_center
	view.warning_wave=[]
	view.warning_sources=[]
	view.staging=""
	preview_sources=[]
	preview_wave=[]
	# Restore player magnification after the composed forecast overview.
	view.scale=Vector2.ONE*camera_requested
	center_preparation_camera()
	showing_recap=false
	shop_page=0
	modal.hide()
	menu_open=false
	changed()

func wave_trait(kind):
	return {"basic":"Heads toward core cells.","wave":"Weaves while approaching.","jumper":"Leaps forward; invulnerable during the leap.","hungry":"Consumes virus protein to gain health.","swarmer":"Groups with nearby viruses.","seeker":"Can divert toward immune cells.","avoider":"Avoids nearby immune cells."}.get(kind,"")

func virus_description(key):
	return {
		"basic":"A basic virus that approaches blood cells.",
		"wave":"Health: 1\nMoves along a wave-shaped path.",
		"jumper":"Moves slowly, then leaps forward. Invulnerable while jumping.",
		"hungry":"Absorbs Virus Protein to gain health.",
		"swarmer":"Health: 1\nAttracted to other viruses and attaches to them.",
		"seeker":"Health: 2\nSeeks immune cells within range.",
		"avoider":"Health: 1\nAvoids nearby immune cells.",
		"pusher":"Experimental · Health: 1\nPushes nearby immune cells when killed."
	}.get(key,"")

func show_virus_catalog():
	var col=clear_modal("Virus atlas · "+str(sim.available_virus_keys().size())+" viruses","Meet the invaders emerging from infection sources.")
	modal_panel.size=Vector2(940,0)
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",24)
	col.add_child(row)
	var list=ItemList.new()
	list.custom_minimum_size=Vector2(280,420)
	row.add_child(list)
	var info=VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var preview=preload("res://scripts/ui/virus_preview.gd").new()
	preview.custom_minimum_size=Vector2(0,150)
	info.add_child(preview)
	var facts=RichTextLabel.new()
	facts.bbcode_enabled=true
	facts.custom_minimum_size=Vector2(540,240)
	info.add_child(facts)
	var keys=sim.available_virus_keys()
	var select=func(index):
		var key=keys[index]
		preview.kind=key
		facts.text="[font_size=26]"+key.capitalize()+" Virus[/font_size]\n\n"+virus_description(key)+"\n\n[color=#65716f]Infection sources release viruses into the field. Protect your red blood cells.[/color]"
	for key in keys: list.add_item(key.capitalize()+" Virus")
	list.item_selected.connect(select)
	list.select(0)
	select.call(0)
	button(col,"Back to Codex" if browsing_from_main_menu() else "Back",show_codex if browsing_from_main_menu() else show_settings)

func layout_incoming():
	await get_tree().process_frame
	if not is_instance_valid(incoming): return
	incoming.custom_minimum_size.y=clampf(incoming.get_content_height(),44,580)
	income_panel.size.y=incoming.custom_minimum_size.y+18
	income_panel.position.y=(900-income_panel.size.y)*0.5
	var show_panel=sim.phase=="shop" and not gym_mode
	var destination=-8.0 if show_panel else -220.0
	if incoming_tween and incoming_tween.is_running(): incoming_tween.kill()
	if show_panel: income_panel.show()
	if is_equal_approx(income_panel.position.x,destination):
		income_panel.visible=show_panel
		return
	incoming_tween=create_tween()
	incoming_tween.tween_property(income_panel,"position:x",destination,0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not show_panel: incoming_tween.tween_callback(income_panel.hide)

func show_battle_replay():
	var data=battle_replay.last
	if data.is_empty() and FileAccess.file_exists(save_path+".replay"):
		data=JSON.parse_string(FileAccess.get_file_as_string(save_path+".replay"))
	var col=clear_modal("Last battle replay","Read-only playback · your current run and rewards are unchanged.")
	modal_panel.set_meta("pause_for_settings",true)
	var checked=preload("res://scripts/battle_replay.gd").open(data)
	if checked.has("error"):
		var error=Label.new();error.text=checked.error;col.add_child(error)
	else:
		var player=preload("res://scripts/ui/replay_view.gd").new();player.data=data;col.add_child(player)
	button(col,"Close",func():modal.hide(),Vector2(220,44))
