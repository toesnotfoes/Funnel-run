extends Node3D
# Native Godot migration prototype. The track library comes from the original JS geometry.
const RADIUS = 0.12
const CATEGORIES = ["All pieces","Track","Turns","Tubes","Splitters","Machines","Festive","Rails","Clockwork","Toybox","Dark tunnels","Alpine Christmas","Wide tracks","Candyworks","Nova Scotia"]
var catalogue: Array = []
var category_picker: OptionButton
var search_box: LineEdit
var terminal_flags: Array[bool] = []
var cache_order: Array[String] = []
var routes: Dictionary = {}
var pieces: Array[Node3D] = []
var sockets: Array[Transform3D] = []
var open_ports: Array[Transform3D] = []
var port_history: Array = []
var layout_ports: Array[int] = []
var active_port: int = 0
var presents_mode: bool = false
var auto_mode: bool = false
var launch_remaining: int = 0
var launch_delay: float = 0.0
var delivered: int = 0
var stone_mat: StandardMaterial3D
var mortar_mat: StandardMaterial3D
var round_mesh = SphereMesh.new()
var marbles: Array[RigidBody3D] = []
var mesh_cache: Dictionary = {}
var camera: Camera3D
var chooser: OptionButton
var status: Label
var focus = Vector3(3, 3, 0)
var orbit_yaw = 0.45
var orbit_pitch = 0.52
var distance = 8.5
var follow = false
var camera_mode = 0
var ride_direction = Vector3.RIGHT
var layout_ids: Array[String] = []
var layout_slopes: Array[float] = []
var restoring = false
const SAVE_PATH = "user://funnel_run_layout.json"
var pointer_down = false
var selected_pitch_offset = 0.0
var snow_mat: StandardMaterial3D
var timber: StandardMaterial3D
var brass: StandardMaterial3D
var red: StandardMaterial3D
var green: StandardMaterial3D
var dough: StandardMaterial3D
var face_mat: StandardMaterial3D
var dark: StandardMaterial3D
var warm: StandardMaterial3D
var box_mesh = BoxMesh.new()
var rod_mesh = CylinderMesh.new()
var bakers: Array[Dictionary] = []
var original_art: Dictionary = {}
var art_cache: Dictionary = {}
var ghost: Node3D
var preview_key = ""
var preview_dirty = true
var ghost_mat: StandardMaterial3D
var ui_root: Control
var ui_toggle: Button
var pan_mode = false
var dark_wood: StandardMaterial3D
var cream: StandardMaterial3D
var status_counter = 0.0
var elapsed = 0.0
const PLATFORM = Vector3(-7.3,5.0,0.0)
var player = PLATFORM
var view_yaw = 0.0
var view_pitch = -0.19
var flying = false
var movement = Vector2.ZERO
var joy_pad: Panel
var joy_knob: Panel
var joy_touch = -1
var joy_mouse = false
var roll_button: Button
var roll_held = false
var roll_charge = 0.0
var launch_power = 0.35
var launch_aim = 0.0
var launch_z = 0.0
var launch_serial = 0
var height_axis = 0.0
var more_panel: Control
var ride_look = Vector3.RIGHT
var guide_direction = Vector3.RIGHT
var guide_clock = 0.0
var smooth_visuals: Dictionary = {}
var category_tabs: HBoxContainer
var category_buttons: Array[Button] = []
var launch_lane_mat: StandardMaterial3D

func vector(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

func basis_from(a: Array) -> Basis:
	return Basis(Vector3(a[0],a[3],a[6]), Vector3(a[1],a[4],a[7]), Vector3(a[2],a[5],a[8]))

func material(c: Color, roughness: float = 0.7, metal: float = 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = roughness
	m.metallic = metal
	return m

func _ready() -> void:
	box_mesh.size = Vector3.ONE
	round_mesh.radius = 0.5
	round_mesh.height = 1.0
	round_mesh.radial_segments = 16
	round_mesh.rings = 8
	rod_mesh.top_radius = 1.0
	rod_mesh.bottom_radius = 1.0
	rod_mesh.height = 1.0
	rod_mesh.radial_segments = 10
	snow_mat = material(Color("eeeae4"), 0.95)
	timber = material(Color("855539"),0.67)
	launch_lane_mat = material(Color("c89458"),0.38,0.04)
	stone_mat = material(Color("938b81"),0.92)
	mortar_mat = material(Color("67635c"),0.96)
	brass = material(Color("c6a66b"), 0.32, 0.65)
	red = material(Color("a82e45"), 0.46)
	green = material(Color("295740"))
	dough = material(Color("d4a26b"), 0.88)
	face_mat = material(Color("efbb94"))
	dark = material(Color("312f2b"))
	warm = material(Color("ffe3ac"))
	warm.emission_enabled = true
	warm.emission = Color("ffc775")
	warm.emission_energy_multiplier = 1.3
	var records = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalogue.json"))
	if records is Array:
		catalogue = records
	dark_wood = material(Color("392a25"),0.8)
	cream = material(Color("f8dcb0"),0.62)
	var original = JSON.parse_string(FileAccess.get_file_as_string("res://assets/original_pieces/manifest.json")) if FileAccess.file_exists("res://assets/original_pieces/manifest.json") else {}
	if original is Dictionary:
		original_art = original
	ghost_mat = material(Color(0.39,0.86,0.65,0.26),0.55)
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	setup_room()
	setup_ui()
	if not restore_layout():
		reset_layout()

func setup_room() -> void:
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("171a24")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e0c8b4")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.04
	world.environment = env
	add_child(world)
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48,-25,0)
	light.light_color = Color("ffe7cc")
	light.light_energy = 0.72
	light.directional_shadow_max_distance = 24.0
	light.shadow_bias = 0.045
	light.shadow_enabled = true
	add_child(light)
	var floor_body = StaticBody3D.new()
	add_child(floor_body)
	box(floor_body, Vector3(0,-0.20,0),Vector3(100,0.4,100),dark_wood)
	# A real wooden exhibition table and warm Christmas workshop backdrop.
	box(self,Vector3(0,-0.30,0),Vector3(28,0.56,24),timber)
	box(self,Vector3(0,-0.09,0),Vector3(27.8,0.17,23.8),snow_mat)
	for side in [-1.0,1.0]:
		box(self,Vector3(0,7.0,side*15.0),Vector3(32,14,0.25),dark_wood)
		for x in range(-14,15,2):
			box(self,Vector3(x,5.7,side*14.81),Vector3(0.09,11.4,0.14),timber)
		box(self,Vector3(0,1.1,side*14.75),Vector3(32,0.20,0.35),timber)
		box(self,Vector3(0,4.8,side*14.75),Vector3(32,0.20,0.35),timber)
		for x in [-10.0,-3.5,3.5,10.0]:
			var panel = material(Color("25384f"),0.35)
			panel.emission_enabled = true
			panel.emission = Color("4b6b93")
			panel.emission_energy_multiplier = 0.45
			box(self,Vector3(x,8.0,side*14.72),Vector3(4.1,4.9,0.12),panel)
			for dx in [-2.12,0.0,2.12]:
				box(self,Vector3(x+dx,8.0,side*14.62),Vector3(0.13,5.15,0.18),timber)
			for y in [5.52,8.0,10.48]:
				box(self,Vector3(x,y,side*14.62),Vector3(4.40,0.13,0.18),timber)
			for j in range(10):
				var u = j/9.0
				sphere(self,Vector3(x-2.1+4.2*u,5.35-0.25*sin(PI*u),side*14.45),Vector3.ONE*0.12,[red,warm,green][j%3])
	for x in [-7.0,3.0,10.0]:
		var glow = OmniLight3D.new()
		glow.light_color = Color("ffd4a1")
		glow.light_energy = 1.7
		glow.omni_range = 12.0
		glow.shadow_enabled = false
		add_child(glow)
		glow.position = Vector3(x,8.0,2.5)
	make_launch_platform()
	var shape = BoxShape3D.new()
	shape.size = Vector3(100,0.4,100)
	var collider = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = -0.2
	floor_body.add_child(collider)
	camera = Camera3D.new()
	camera.fov = 68
	camera.near = 0.035
	camera.position = Vector3(-4,7,8)
	camera.current = true
	add_child(camera)

func solid_box(parent: Node3D, pos: Vector3, dimensions: Vector3, mat: Material, angle: float = 0.0) -> void:
	var body = StaticBody3D.new()
	parent.add_child(body)
	body.position = pos
	body.rotation.y = angle
	box(body,Vector3.ZERO,dimensions,mat)
	var shape = BoxShape3D.new()
	shape.size = dimensions
	var col = CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	var surface = PhysicsMaterial.new()
	surface.friction = 0.10
	body.physics_material_override = surface

func make_launch_platform() -> void:
	var stage = Node3D.new()
	stage.name = "Christmas rolling platform"
	add_child(stage)
	box(stage,Vector3(-6.0,4.68,0),Vector3(6.0,0.34,4.5),timber)
	for x in [-8.7,-6.0,-3.35]:
		for z in [-2.05,2.05]:
			box(stage,Vector3(x,2.3,z),Vector3(0.25,4.6,0.25),dark_wood)
			box(stage,Vector3(x,0.13,z),Vector3(0.48,0.26,0.48),stone_mat)
			lantern_post(stage,Vector3(x,4.95,z))
	for z in [-2.0,2.0]:
		box(stage,Vector3(-6.0,4.45,z),Vector3(5.8,0.14,0.18),dark_wood)
		for i in range(17):
			var x = -8.65+i*0.33
			box(stage,Vector3(x,5.22,z),Vector3(0.06,0.48,0.06),timber)
			sphere(stage,Vector3(x,5.47,z),Vector3.ONE*0.075,[red,warm,green][i%3])
		box(stage,Vector3(-6.0,5.48,z),Vector3(5.9,0.08,0.08),timber)
		box(stage,Vector3(-6.0,4.90,z*0.83),Vector3(5.9,0.12,0.48),snow_mat)
	# The original-style horizontal rolling lane and tapered track entrance.
	solid_box(stage,Vector3(-5.83,4.97,0),Vector3(5.66,0.06,1.62),launch_lane_mat)
	for side in [-1.0,1.0]:
		solid_box(stage,Vector3(-6.72,5.13,side*0.81),Vector3(3.88,0.26,0.07),timber)
		var a = Vector3(-4.79,5.13,side*0.81)
		var b = Vector3(-3.0,5.13,side*0.28)
		var d = b-a
		solid_box(stage,(a+b)*0.5,Vector3(d.length(),0.26,0.07),timber,atan2(-d.z,d.x))
		for i in range(6):
			var x = -8.32+i*0.62
			box(stage,Vector3(x,4.94,side*1.15),Vector3(0.44,0.04,0.36),dark_wood)
			food(stage,["cookie","ginger-bread","croissant","chocolate","muffin","loaf"][i],Vector3(x,4.97,side*1.15),0.20)
	var lamp = OmniLight3D.new()
	lamp.light_color = Color("ffcf90")
	lamp.light_energy = 0.95
	lamp.omni_range = 6.5
	stage.add_child(lamp)
	lamp.position = Vector3(-5.4,7.4,0)

func box(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	m.mesh = box_mesh
	m.material_override = mat
	parent.add_child(m)
	m.position = p
	m.scale = size
	return m

func sphere(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var obj = MeshInstance3D.new()
	obj.mesh = round_mesh
	obj.material_override = mat
	parent.add_child(obj)
	obj.position = p
	obj.scale = size
	return obj

func setup_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	var root = Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = festive_theme()
	ui_root = root
	var top = VBoxContainer.new()
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_right = -12
	top.offset_top = 12
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size.y = 54
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	top.add_child(scroll)
	category_tabs = HBoxContainer.new()
	scroll.add_child(category_tabs)
	category_picker = OptionButton.new()
	root.add_child(category_picker)
	category_picker.hide()
	for i in range(CATEGORIES.size()):
		category_picker.add_item(CATEGORIES[i])
		var tab = Button.new()
		tab.text = CATEGORIES[i]
		tab.custom_minimum_size = Vector2(108,48)
		tab.toggle_mode = true
		category_tabs.add_child(tab)
		category_buttons.append(tab)
		tab.pressed.connect(select_category.bind(i))
	category_buttons[1].button_pressed = true
	category_picker.select(1)
	search_box = LineEdit.new()
	search_box.placeholder_text = "Search the track library"
	search_box.custom_minimum_size.y = 40
	top.add_child(search_box)
	var pick_row = HBoxContainer.new()
	top.add_child(pick_row)
	var previous = add_button(pick_row,"‹",func(): next_piece(-1))
	previous.size_flags_horizontal = Control.SIZE_FILL
	previous.custom_minimum_size.x = 55
	chooser = OptionButton.new()
	chooser.custom_minimum_size = Vector2(0,58)
	chooser.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chooser.fit_to_longest_item = false
	chooser.add_theme_font_size_override("font_size",18)
	pick_row.add_child(chooser)
	var next = add_button(pick_row,"›",func(): next_piece(1))
	next.size_flags_horizontal = Control.SIZE_FILL
	next.custom_minimum_size.x = 55
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size",17)
	var info = PanelContainer.new()
	info.add_child(status)
	top.add_child(info)
	var hud_style = StyleBoxFlat.new()
	hud_style.bg_color = Color(0.065,0.16,0.12,0.89)
	hud_style.border_color = Color("c9ad78")
	hud_style.set_border_width_all(2)
	hud_style.set_corner_radius_all(14)
	hud_style.content_margin_left = 12
	hud_style.content_margin_right = 12
	info.add_theme_stylebox_override("panel",hud_style)
	search_box.text_changed.connect(func(_s): refresh_catalogue())
	chooser.item_selected.connect(func(_i): preview_dirty = true)
	refresh_catalogue()
	var bottom = HBoxContainer.new()
	root.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -294
	bottom.offset_bottom = -14
	bottom.offset_left = 15
	bottom.offset_right = -15
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left = VBoxContainer.new()
	left.custom_minimum_size.x = 178
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(left)
	add_button(left,"Platform",go_platform)
	var height_row = HBoxContainer.new()
	left.add_child(height_row)
	var up = add_button(height_row,"↑",func(): pass)
	var down = add_button(height_row,"↓",func(): pass)
	up.button_down.connect(func():
		height_axis = 1.0
		flying = true)
	up.button_up.connect(func(): height_axis = 0.0)
	down.button_down.connect(func():
		height_axis = -1.0
		flying = true)
	down.button_up.connect(func(): height_axis = 0.0)
	joy_pad = Panel.new()
	joy_pad.custom_minimum_size = Vector2(170,170)
	joy_pad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(joy_pad)
	var pad_style = StyleBoxFlat.new()
	pad_style.bg_color = Color(0.07,0.17,0.13,0.76)
	pad_style.border_color = Color("8d9876")
	pad_style.set_border_width_all(2)
	pad_style.set_corner_radius_all(90)
	joy_pad.add_theme_stylebox_override("panel",pad_style)
	joy_knob = Panel.new()
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.size = Vector2(66,66)
	joy_pad.add_child(joy_knob)
	var knob_style = StyleBoxFlat.new()
	knob_style.bg_color = Color("d7b77f")
	knob_style.set_corner_radius_all(40)
	joy_knob.add_theme_stylebox_override("panel",knob_style)
	joy_knob.position = Vector2(52,52)
	joy_pad.gui_input.connect(joystick_input)
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(gap)
	var right = VBoxContainer.new()
	right.custom_minimum_size.x = 315
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(right)
	var first_row = HBoxContainer.new()
	right.add_child(first_row)
	add_button(first_row,"New track",new_track)
	add_button(first_row,"Next exit",cycle_port)
	var mode_row = HBoxContainer.new()
	right.add_child(mode_row)
	add_button(mode_row,"Auto",toggle_auto)
	add_button(mode_row,"Marbles / Gifts",toggle_presents)
	var slopes = HBoxContainer.new()
	right.add_child(slopes)
	add_button(slopes,"Slope +",func(): adjust_slope(2.0))
	add_button(slopes,"Slope −",func(): adjust_slope(-2.0))
	var tools_row = HBoxContainer.new()
	right.add_child(tools_row)
	add_button(tools_row,"Camera",cycle_camera)
	add_button(tools_row,"Stop",clear_marbles)
	add_button(tools_row,"More",func(): more_panel.visible = not more_panel.visible)
	var actions = HBoxContainer.new()
	right.add_child(actions)
	add_button(actions,"Undo",undo)
	roll_button = add_button(actions,"Roll",func(): pass)
	roll_button.button_down.connect(begin_roll)
	roll_button.button_up.connect(end_roll)
	var place = add_button(actions,"Place",place_selected)
	for action in [roll_button,place]:
		action.custom_minimum_size.y = 74
		var action_style = StyleBoxFlat.new()
		action_style.bg_color = Color("ab344b") if action == place else Color("367451")
		action_style.border_color = Color("e0bd83")
		action_style.set_border_width_all(3)
		action_style.set_corner_radius_all(33)
		action.add_theme_stylebox_override("normal",action_style)
	more_panel = VBoxContainer.new()
	root.add_child(more_panel)
	more_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	more_panel.offset_left = -218
	more_panel.offset_right = -15
	more_panel.offset_top = -140
	add_button(more_panel,"Roll all 16",func(): launch(16))
	add_button(more_panel,"Save layout",save_layout)
	add_button(more_panel,"Load layout",func(): restore_layout())
	add_button(more_panel,"Aim at track",focus_port)
	more_panel.hide()
	ui_toggle = Button.new()
	layer.add_child(ui_toggle)
	ui_toggle.theme = festive_theme()
	ui_toggle.text = "Hide UI"
	ui_toggle.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	ui_toggle.offset_left = -112
	ui_toggle.offset_right = -8
	ui_toggle.offset_top = 218
	ui_toggle.offset_bottom = 259
	ui_toggle.pressed.connect(func():
		root.visible = not root.visible
		ui_toggle.text = "Hide UI" if root.visible else "Show UI")

func select_category(index: int) -> void:
	category_picker.select(index)
	for i in range(category_buttons.size()):
		category_buttons[i].set_pressed_no_signal(i == index)
	refresh_catalogue()

func next_piece(direction: int) -> void:
	if chooser.item_count == 0:
		return
	chooser.select(posmod(chooser.selected+direction,chooser.item_count))
	preview_dirty = true

func joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and joy_touch == -1:
			joy_touch = event.index
			set_joystick(event.position)
		elif not event.pressed and event.index == joy_touch:
			joy_touch = -1
			set_joystick(joy_pad.size*0.5)
	elif event is InputEventScreenDrag and event.index == joy_touch:
		set_joystick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and joy_touch == -1:
		joy_mouse = event.pressed
		set_joystick(event.position if event.pressed else joy_pad.size*0.5)
	elif event is InputEventMouseMotion and joy_mouse:
		set_joystick(event.position)

func set_joystick(p: Vector2) -> void:
	var center = joy_pad.size*0.5
	var offset = (p-center).limit_length(50.0)
	movement = offset/50.0
	joy_knob.position = center+offset-joy_knob.size*0.5

func go_platform() -> void:
	camera_mode = 0
	player = PLATFORM
	view_yaw = 0.0
	view_pitch = -0.19
	flying = false
	movement = Vector2.ZERO
	if is_instance_valid(joy_pad):
		set_joystick(joy_pad.size*0.5)

func begin_roll() -> void:
	if flying or player.x > -3.1 or camera_mode != 0:
		go_platform()
	roll_held = true
	roll_charge = 0.0

func end_roll() -> void:
	if not roll_held:
		return
	roll_held = false
	launch_power = clampf(roll_charge,0.10,1.0)
	launch_aim = clampf(view_yaw,-0.50,0.50)
	launch_z = clampf(player.z,-0.64,0.64)
	if marbles.size() < 16:
		spawn_payload()
	update_status()

func festive_theme() -> Theme:
	var theme = Theme.new()
	theme.default_font_size = 20
	for kind in ["Button","OptionButton","LineEdit"]:
		for state in ["normal","hover","pressed","focus","disabled"]:
			var style = StyleBoxFlat.new()
			style.bg_color = Color(0.12,0.25,0.20,0.93)
			if state == "pressed":
				style.bg_color = Color("a53249")
			elif state == "hover" or state == "focus":
				style.bg_color = Color("356650")
			style.border_color = Color(0.80,0.67,0.43,0.85)
			style.set_border_width_all(2)
			style.set_corner_radius_all(18)
			style.content_margin_left = 12
			style.content_margin_right = 12
			theme.set_stylebox(state,kind,style)
		for color_name in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			theme.set_color(color_name,kind,Color("fff2dc"))
	return theme

func refresh_catalogue() -> void:
	chooser.clear()
	var query = search_box.text.strip_edges().to_lower()
	for row in catalogue:
		if category_picker.selected > 0 and int(row["category"]) != category_picker.selected - 1:
			continue
		if not query.is_empty() and not str(row["name"]).to_lower().contains(query):
			continue
		var title = str(row["name"])
		if row.get("mechanism_pending", false):
			title += " *"
		chooser.add_item(title)
		chooser.set_item_metadata(chooser.item_count - 1, row["id"])
	if chooser.item_count > 0:
		chooser.select(0)
	preview_dirty = true

func load_route(id: String) -> Dictionary:
	if routes.has(id):
		return routes[id]
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + id + ".json"))
	if not data is Dictionary:
		return {}
	routes[id] = data
	cache_order.append(id)
	if cache_order.size() > 12:
		var old = cache_order.pop_front()
		routes.erase(old)
		mesh_cache.erase(old)
		smooth_visuals.erase(old)
	return data

func add_button(parent: Control, label: String, action: Callable) -> Button:
	var b = Button.new()
	b.text = label
	b.custom_minimum_size.y = 58
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func adjust_slope(degrees: float) -> void:
	selected_pitch_offset = clampf(selected_pitch_offset + deg_to_rad(degrees), -0.25, 0.25)
	update_status()

func update_status() -> void:
	if not is_instance_valid(status):
		return
	preview_dirty = true
	var selection = chooser.get_item_text(chooser.selected) if chooser.selected >= 0 else "Choose a piece"
	status.text = "%s · Height %.1f m · Slope %+.0f°\n%d placed · %d rolling · %d delivered · %s · Auto %s" % [selection,player.y,rad_to_deg(selected_pitch_offset),pieces.size(),marbles.size(),delivered,"Gifts" if presents_mode else "Marbles","on" if auto_mode else "off"]

func reset_layout() -> void:
	clear_marbles()
	for piece in pieces:
		piece.queue_free()
	pieces.clear()
	layout_ids.clear()
	layout_slopes.clear()
	terminal_flags.clear()
	bakers.clear()
	sockets = [Transform3D(Basis.IDENTITY,Vector3(-3,5,0))]
	open_ports = [sockets[0]]
	port_history.clear()
	layout_ports.clear()
	active_port = 0
	delivered = 0
	selected_pitch_offset = 0.0
	restoring = true
	for id in ["ramp","bakeryTube","curR","long","gingerHouse","mini"]:
		place_route(id)
	restoring = false
	go_platform()
	follow = false
	save_layout()
	update_status()

func place_selected() -> void:
	if chooser.selected >= 0:
		place_route(str(chooser.get_item_metadata(chooser.selected)))
		focus_port()
		follow = false
		camera_mode = 0

func undo() -> void:
	if pieces.is_empty():
		return
	clear_marbles()
	var p = pieces.pop_back()
	terminal_flags.pop_back()
	layout_ports.pop_back()
	open_ports.assign(port_history.pop_back())
	active_port = clampi(active_port,0,maxi(0,open_ports.size()-1))
	layout_ids.pop_back()
	layout_slopes.pop_back()
	p.queue_free()
	sockets.pop_back()
	focus_port()
	save_layout()
	update_status()

func append_box(st: SurfaceTool, b: Dictionary) -> void:
	var dims = vector(b["h"]) * 2.0
	var xf = Transform3D(basis_from(b["R"]) * Basis.from_scale(dims),vector(b["c"]))
	st.append_from(box_mesh,0,xf)

func mesh_for(id: String, data: Dictionary) -> Array:
	if mesh_cache.has(id):
		return mesh_cache[id]
	var floor_st = SurfaceTool.new()
	var trim_st = SurfaceTool.new()
	var glass_st = SurfaceTool.new()
	for st in [floor_st,trim_st,glass_st]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts = [0,0,0]
	for b in data["boxes"]:
		if data.get("rail",false) and b["t"] == "b" and not b.has("railEnd"):
			continue
		var index = 2 if b["t"] == "g" else (0 if b["t"] == "b" else 1)
		append_box([floor_st,trim_st,glass_st][index],b)
		counts[index] += 1
	if data.get("rail",false):
		var frames = data["railFrames"]
		for i in range(frames.size()-1):
			for side in [-1.0,1.0]:
				var a = frames[i]
				var b = frames[i+1]
				var rod_y = RADIUS - sqrt(pow(RADIUS+0.042,2.0)-pow(0.152,2.0))
				var start = vector(a["p"]) + vector(a["n"])*rod_y + vector(a["z"])*side*0.152
				var end = vector(b["p"]) + vector(b["n"])*rod_y + vector(b["z"])*side*0.152
				var axis = end-start
				if axis.length() < 0.0001:
					continue
				var rot = Basis(Quaternion(Vector3.UP,axis.normalized()))
				var xf = Transform3D(rot*Basis.from_scale(Vector3(0.042,axis.length()+0.012,0.042)),(start+end)*0.5)
				trim_st.append_from(rod_mesh,0,xf)
				counts[1] += 1
	var results: Array = []
	var lane = material(Color.hex((int(data["color"]) << 8) | 255),0.38,0.1)
	var glass = material(Color(0.72,0.89,0.94,0.15),0.12)
	if data.get("darkTube",false):
		glass.albedo_color = Color("34474f")
	glass.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if data.get("darkTube",false) else BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in range(3):
		if counts[i] == 0:
			continue
		var st = [floor_st,trim_st,glass_st][i]
		st.set_material([lane,brass,glass][i])
		var mesh = st.commit()
		results.append([mesh,mesh.create_trimesh_shape()])
	if data.has("bowl"):
		var bowl_mesh = make_bowl(data["bowl"], lane)
		var bowl_shape = bowl_mesh.create_trimesh_shape()
		bowl_shape.backface_collision = true
		results.append([bowl_mesh,bowl_shape])
	mesh_cache[id] = results
	return results

func bowl_vertex(d: Dictionary, r: float, theta: float) -> Vector3:
	var rh = float(d["rh"])
	var rt = float(d["rt"])
	var u = clampf((r-rh)/(rt-rh),0.0,1.0)
	var soft = sqrt(u+0.018)-sqrt(0.018)
	var normalized = soft/(sqrt(1.018)-sqrt(0.018))
	var depth = 0.10 if absf(rt-1.43)<0.001 else 0.0
	var profile = 0.82*normalized+0.18*u-16.0*depth*u*u*(1.0-u)*(1.0-u)
	if absf(rt-1.34)<0.001:
		profile = 0.45*normalized+0.35*u+0.20*u*u
	return vector(d["c"]) + Vector3(r*cos(theta),float(d["k"])*pow(rt-rh,1.5)*profile,r*sin(theta))

func make_bowl(d: Dictionary, mat: Material) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rh = float(d["rh"])
	var rt = float(d["rt"])
	for i in range(16):
		var r0 = lerpf(rh,rt,i/16.0)
		var r1 = lerpf(rh,rt,(i+1)/16.0)
		for j in range(64):
			var a = TAU*j/64.0
			var b = TAU*(j+1)/64.0
			var v0 = bowl_vertex(d,r0,a)
			var v1 = bowl_vertex(d,r1,a)
			var v2 = bowl_vertex(d,r1,b)
			var v3 = bowl_vertex(d,r0,b)
			for v in [v0,v1,v2,v0,v2,v3]:
				st.add_vertex(v)
	st.generate_normals()
	st.set_material(mat)
	return st.commit()

func place_route(id: String) -> void:
	if open_ports.is_empty():
		status.text = "No open track exits. Undo or start a new track."
		return
	var data: Dictionary = load_route(id)
	if data.is_empty():
		return
	active_port = clampi(active_port,0,open_ports.size()-1)
	var socket: Transform3D = open_ports[active_port]
	port_history.append(open_ports.duplicate())
	layout_ports.append(active_port)
	open_ports.remove_at(active_port)
	var q = Node3D.new()
	q.name = id
	add_child(q)
	var orient = socket.basis * Basis(Vector3.BACK,selected_pitch_offset) * basis_from(data["rotation"])
	q.transform = Transform3D(orient,socket.origin)
	var body = StaticBody3D.new()
	q.add_child(body)
	var physics_mat = PhysicsMaterial.new()
	physics_mat.friction = 0.12
	physics_mat.bounce = 0.03
	body.physics_material_override = physics_mat
	var has_original = attach_original_art(q,id)
	var smooth = false
	if not has_original:
		smooth = attach_smooth_lane(q,id,data)
	for pair in mesh_for(id,data):
		if not has_original and not smooth:
			var instance = MeshInstance3D.new()
			instance.mesh = pair[0]
			q.add_child(instance)
		var collider = CollisionShape3D.new()
		collider.shape = pair[1]
		body.add_child(collider)
	var runs = data.get("runs",[])
	var guide = []
	if data.has("path"):
		guide.append(data["path"])
	for run in runs:
		if run.has("path"):
			guide.append(run["path"])
	var guide_world = []
	for route in guide:
		var points = PackedVector3Array()
		for pt in route:
			points.append(q.to_global(vector(pt)))
		if points.size() > 1:
			guide_world.append(points)
	q.set_meta("guide_world",guide_world)
	pieces.append(q)
	layout_ids.append(id)
	layout_slopes.append(selected_pitch_offset)
	var terminal: bool = data["ends"].is_empty()
	terminal_flags.append(terminal)
	var next_index = open_ports.size()
	for e in data["ends"]:
		var end_world = q.to_global(vector(e["p"]))
		var next_yaw = atan2(-orient.x.z,orient.x.x) + float(e.get("yaw",0))
		open_ports.append(Transform3D(Basis(Vector3.UP,next_yaw),end_world))
	active_port = mini(next_index,maxi(0,open_ports.size()-1))
	sockets.append(socket)
	add_snow(q,data,has_original)
	if not has_original and id in ["bakeryTube","chocolateKitchenTube","toyAssemblyTube","giftWrappingTube","gingerHouse"]:
		workshop(q,id,data)
	if data.has("springStages"):
		add_springs(q,data,has_original)
	if id in ["boost","brake","basket"]:
		add_route_trigger(q,id,data)
	selected_pitch_offset = 0.0
	if not restoring:
		save_layout()
	update_status()

# A continuous rendered trough, independent of the coarse collision boxes.
func attach_smooth_lane(q: Node3D, id: String, data: Dictionary) -> bool:
	if data.get("rail",false) or data.get("glass",false) or data.has("bowl") or data.has("zone") or not data.has("path"):
		return false
	if not smooth_visuals.has(id):
		var pts = data["path"]
		if pts.size() < 2:
			return false
		var half_width = 0.28
		var w = data.get("w",0.56)
		if w is float or w is int:
			half_width = clampf(float(w)*0.5,0.27,0.95)
		var profile = [Vector2(-half_width-0.035,0.31),Vector2(-half_width,0.31),Vector2(-half_width+0.035,0.15),Vector2(-half_width+0.075,0.025),Vector2(-half_width+0.13,0.0),Vector2(half_width-0.13,0.0),Vector2(half_width-0.075,0.025),Vector2(half_width-0.035,0.15),Vector2(half_width,0.31),Vector2(half_width+0.035,0.31)]
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows = []
		for i in range(pts.size()):
			var point = vector(pts[i])
			var tangent = (vector(pts[mini(i+1,pts.size()-1)])-vector(pts[maxi(0,i-1)])).normalized()
			var side = tangent.cross(Vector3.UP).normalized()
			if side.length_squared() < 0.1:
				return false
			var normal = side.cross(tangent).normalized()
			var row = []
			for p in profile:
				row.append(point+side*p.x+normal*p.y)
			rows.append(row)
		for i in range(rows.size()-1):
			for j in range(profile.size()-1):
				for v in [rows[i][j],rows[i+1][j],rows[i][j+1],rows[i+1][j],rows[i+1][j+1],rows[i][j+1]]:
					st.add_vertex(v)
		st.index()
		st.generate_normals()
		var lane_mat = material(Color.hex((int(data["color"]) << 8)|255).lerp(Color("a88055"),0.12),0.42,0.06)
		lane_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(lane_mat)
		smooth_visuals[id] = st.commit()
	var mesh = MeshInstance3D.new()
	mesh.mesh = smooth_visuals[id]
	q.add_child(mesh)
	return true

func attach_original_art(q: Node3D, id: String) -> bool:
	if not original_art.has(id):
		return false
	var asset_path = "res://assets/original_pieces/" + id + ".glb"
	if not ResourceLoader.exists(asset_path):
		return false
	if not art_cache.has(id):
		art_cache[id] = load(asset_path)
	var scene = art_cache[id] as PackedScene
	if scene == null:
		return false
	var art = scene.instantiate() as Node3D
	if art == null:
		return false
	q.add_child(art)
	return true

func update_preview() -> void:
	preview_dirty = false
	if not is_instance_valid(chooser) or chooser.selected < 0 or open_ports.is_empty():
		if is_instance_valid(ghost):
			ghost.queue_free()
			ghost = null
		preview_key = ""
		return
	var id = str(chooser.get_item_metadata(chooser.selected))
	var key = "%s:%s:%s:%s" % [id, str(selected_pitch_offset), str(open_ports[active_port]),str(pieces.size())]
	if key == preview_key and is_instance_valid(ghost):
		return
	preview_key = key
	if is_instance_valid(ghost):
		ghost.queue_free()
	ghost = Node3D.new()
	add_child(ghost)
	var data = load_route(id)
	if data.is_empty():
		return
	var port = open_ports[active_port]
	ghost.transform = Transform3D(port.basis*Basis(Vector3.BACK,selected_pitch_offset)*basis_from(data["rotation"]),port.origin)
	for pair in mesh_for(id,data):
		var m = MeshInstance3D.new()
		m.mesh = pair[0]
		m.material_override = ghost_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(m)

func add_snow(q: Node3D, data: Dictionary, has_original: bool = false) -> void:
	var runs = data.get("runs",[{"path":data.get("path",[])}])
	var all_points: Array[Vector3] = []
	for route in runs:
		for v in route.get("path",[]):
			all_points.append(vector(v))
	var snow_transforms: Array[Transform3D] = []
	var decor_count = 0
	var workshop_piece = str(q.name) in ["bakeryTube","gingerHouse","chocolateKitchenTube","toyAssemblyTube","giftWrappingTube"]
	var edge = maxf(0.42,float(data.get("w",0.56))*0.5+0.16)
	for route in runs:
		var points = route.get("path",[])
		if points.size() < 2:
			continue
		var last = vector(points[0])
		var accumulated = 1.0
		var prop_distance = 1.6
		var samples = 0
		for i in range(points.size()):
			var p = vector(points[i])
			var step = p.distance_to(last)
			last = p
			accumulated += step
			prop_distance += step
			if accumulated < 0.47 and i != points.size()-1:
				continue
			accumulated = 0.0
			samples += 1
			var direction = (vector(points[mini(i+1,points.size()-1)])-vector(points[maxi(0,i-1)])).normalized()
			var lateral = direction.cross(Vector3.UP).normalized()
			if lateral.length_squared() < 0.01:
				continue
			for sign_side in [-1.0,1.0]:
				var snow_pos = p + lateral*sign_side*(edge+0.48) - Vector3.UP*0.32
				if not has_original:
					snow_transforms.append(Transform3D(Basis.from_scale(Vector3(1.30,0.51,1.20)),snow_pos))
			if samples%4 == 1 and not data.has("bowl"):
				var base_world = q.to_global(p)
				if base_world.y > 0.55:
					var height = base_world.y-0.28
					var support = box(q,Vector3.ZERO,Vector3.ONE,timber)
					support.global_transform = Transform3D(Basis.from_scale(Vector3(0.30,height,0.30)),Vector3(base_world.x,height*0.5,base_world.z))
					support.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var footing = box(q,Vector3.ZERO,Vector3.ONE,stone_mat)
					footing.global_transform = Transform3D(Basis.from_scale(Vector3(0.52,0.22,0.52)),Vector3(base_world.x,0.11,base_world.z))
					var crown = box(q,Vector3.ZERO,Vector3.ONE,timber)
					crown.global_transform = Transform3D(Basis.from_scale(Vector3(0.62,0.14,0.62)),Vector3(base_world.x,height-0.03,base_world.z))
			if has_original or workshop_piece or data.has("bowl") or prop_distance < 1.8 or decor_count >= 7:
				continue
			prop_distance = 0.0
			var sign_side = -1.0 if (samples+pieces.size())%2 == 0 else 1.0
			var pos = p + lateral*sign_side*(edge+0.92) - Vector3.UP*0.13
			if all_points.any(func(v): return Vector2(v.x-pos.x,v.z-pos.z).length() < edge+0.50 and absf(v.y-pos.y)<1.4):
				continue
			var scene = Node3D.new()
			q.add_child(scene)
			scene.position = pos
			scene.rotation.y = atan2(-direction.z,direction.x)
			var variant = posmod(int(hash(str(q.name)))+samples+pieces.size(),9)
			if variant == 0:
				market_stall(scene, decor_count+pieces.size())
			elif variant == 1:
				masonry(scene)
			elif variant == 2:
				lantern_post(scene,Vector3.ZERO)
				add_pine(scene,Vector3(0.35,0,0.15),0.72)
			elif variant == 3:
				add_pine(scene,Vector3.ZERO,1.1)
				add_pine(scene,Vector3(0.32,0,0.28),0.52)
			elif variant == 4:
				gift_stack(scene)
			elif variant == 5 or variant == 6:
				village_cottage(scene,variant==6)
			elif variant == 7:
				market_stall(scene, decor_count+pieces.size()+1)
			else:
				snowman(scene)
			decor_count += 1
	if not snow_transforms.is_empty():
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = round_mesh
		mm.instance_count = snow_transforms.size()
		for i in range(snow_transforms.size()):
			mm.set_instance_transform(i,snow_transforms[i])
		var snow = MultiMeshInstance3D.new()
		snow.multimesh = mm
		snow.material_override = snow_mat
		snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.add_child(snow)

func village_cottage(q: Node3D, bakery: bool) -> void:
	var wall = dough if bakery else material(Color("a49b83"),0.9)
	box(q,Vector3(0,0.055,0),Vector3(1.0,0.11,0.88),stone_mat)
	box(q,Vector3(0,0.52,0),Vector3(0.94,0.96,0.82),wall)
	for x in [-0.44,0.44]:
		for z in [-0.41,0.41]:
			box(q,Vector3(x,0.53,z),Vector3(0.09,1.03,0.09),timber)
	for sign_side in [-1.0,1.0]:
		var roof = box(q,Vector3(0,1.14,sign_side*0.25),Vector3(1.10,0.10,0.64),red if bakery else green)
		roof.rotation.x = sign_side*0.58
		var snow = box(q,Vector3(0,1.21,sign_side*0.25),Vector3(1.14,0.09,0.66),snow_mat)
		snow.rotation.x = sign_side*0.58
		for x in [-0.29,0.29]:
			box(q,Vector3(x,0.67,sign_side*0.422),Vector3(0.20,0.28,0.035),warm)
			for dx in [-0.115,0.115]:
				box(q,Vector3(x+dx,0.67,sign_side*0.45),Vector3(0.032,0.34,0.044),cream)
			box(q,Vector3(x,0.67,sign_side*0.455),Vector3(0.022,0.28,0.04),timber)
			for y in [0.51,0.67,0.83]:
				box(q,Vector3(x,y,sign_side*0.45),Vector3(0.26,0.032,0.048),cream)
		for j in range(8):
			sphere(q,Vector3(-0.48+j*0.137,0.97-0.05*sin(j*PI/7.0),sign_side*0.51),Vector3.ONE*0.045,[warm,red,green][j%3])
	box(q,Vector3(0,0.34,0.43),Vector3(0.21,0.60,0.055),green)
	box(q,Vector3(0,0.055,0.53),Vector3(0.33,0.11,0.20),stone_mat)
	box(q,Vector3(0.28,1.31,-0.17),Vector3(0.16,0.45,0.17),wall)
	box(q,Vector3(0.28,1.55,-0.17),Vector3(0.21,0.06,0.22),snow_mat)
	if bakery:
		box(q,Vector3(0,0.39,-0.47),Vector3(0.65,0.05,0.18),timber)
		for i in range(4):
			food(q,["loaf","croissant","cookie","ginger-bread"][i],Vector3(-0.24+i*0.16,0.42,-0.48),0.135)

func snowman(q: Node3D) -> void:
	for v in [Vector4(0,0.19,0,0.38),Vector4(0,0.47,0,0.30),Vector4(0,0.69,0,0.23)]:
		sphere(q,Vector3(v.x,v.y,v.z),Vector3.ONE*v.w,snow_mat)
	for x in [-0.045,0.045]:
		sphere(q,Vector3(x,0.72,0.106),Vector3.ONE*0.026,dark)
	sphere(q,Vector3(0,0.68,0.137),Vector3(0.044,0.045,0.105),dough)
	box(q,Vector3(0,0.82,0),Vector3(0.28,0.045,0.27),dark)
	box(q,Vector3(0,0.90,0),Vector3(0.17,0.15,0.17),dark)
	box(q,Vector3(0,0.58,0.04),Vector3(0.28,0.075,0.25),red)
	box(q,Vector3(0.10,0.44,0.13),Vector3(0.075,0.22,0.04),red)
	lantern_post(q,Vector3(0.43,0,0.05))

func lantern_post(q: Node3D, p: Vector3) -> void:
	box(q,p+Vector3.UP*0.045,Vector3(0.16,0.09,0.16),stone_mat)
	box(q,p+Vector3.UP*0.36,Vector3(0.045,0.66,0.045),dark)
	box(q,p+Vector3.UP*0.73,Vector3(0.15,0.19,0.15),warm)
	for x in [-0.072,0.072]:
		for z in [-0.072,0.072]:
			box(q,p+Vector3(x,0.73,z),Vector3(0.014,0.21,0.014),dark)
	box(q,p+Vector3.UP*0.85,Vector3(0.19,0.055,0.19),dark)
	box(q,p+Vector3.UP*0.89,Vector3(0.18,0.04,0.18),snow_mat)

func masonry(q: Node3D) -> void:
	box(q,Vector3(0,0.31,0),Vector3(0.94,0.62,0.20),mortar_mat)
	for row in range(4):
		for j in range(4):
			var x = -0.345+float(j)*0.23+0.04*(row%2)
			box(q,Vector3(x,0.078+row*0.15,0),Vector3(0.217,0.135,0.22),stone_mat)
	box(q,Vector3(0,0.64,0),Vector3(1.04,0.10,0.30),snow_mat)
	for i in range(6):
		var x = -0.40+i*0.16
		var y = 0.56-0.06*sin(PI*i/5.0)
		sphere(q,Vector3(x,y,-0.14),Vector3(0.20,0.09,0.09),green)
		sphere(q,Vector3(x,y,-0.19),Vector3.ONE*0.045,[red,warm,brass][i%3])

func gift_stack(q: Node3D) -> void:
	for i in range(3):
		var x = -0.25+i*0.24
		var h = 0.22+0.06*(i%2)
		box(q,Vector3(x,h/2,0),Vector3(0.21,h,0.21),[red,green,brass][i])
		box(q,Vector3(x,h/2,0),Vector3(0.045,h+0.01,0.22),brass)
		box(q,Vector3(x,h/2,0),Vector3(0.22,h+0.01,0.045),brass)

func market_stall(q: Node3D, seed: int) -> void:
	box(q,Vector3(0,0.26,0),Vector3(0.82,0.52,0.56),timber)
	box(q,Vector3(0,0.55,0),Vector3(0.91,0.06,0.62),dough)
	for x in [-0.40,0.40]:
		for z in [-0.25,0.25]:
			box(q,Vector3(x,0.87,z),Vector3(0.045,0.68,0.045),timber)
	for i in range(7):
		var roof = box(q,Vector3(-0.45+i*0.15,1.22,0),Vector3(0.15,0.06,0.78),red if i%2==0 else snow_mat)
		roof.rotation.x = -0.12
	var foods = ["loaf-round","croissant","ginger-bread","muffin","cookie"] if seed%2==0 else ["chocolate","cup-coffee","donut-sprinkles","cookie-chocolate","candy-bar"]
	for i in range(4):
		box(q,Vector3(-0.30+i*0.20,0.30,0.295),Vector3(0.16,0.42,0.025),green if seed%2==0 else red)
		box(q,Vector3(-0.30+i*0.20,0.36,0.315),Vector3(0.075,0.025,0.02),brass)
	for i in range(3):
		food(q,foods[(i+2)%5],Vector3(-0.27+i*0.25,0.58,-0.20),0.15)
	for i in range(5):
		food(q,foods[i],Vector3(-0.30+i*0.15,0.58,0.08 if i%2 else -0.09),0.14)
	for i in range(5):
		sphere(q,Vector3(-0.40+i*0.20,1.17,0.39),Vector3.ONE*0.045,warm)

func add_pine(q: Node3D, p: Vector3, height: float) -> void:
	box(q,p+Vector3.UP*height*0.17,Vector3(0.07,height*0.34,0.07),timber)
	for i in range(3):
		var cone = CylinderMesh.new()
		cone.top_radius = 0.025
		cone.bottom_radius = height*(0.37-i*0.075)
		cone.height = height*0.50
		cone.radial_segments = 9
		var branch = MeshInstance3D.new()
		branch.mesh = cone
		branch.material_override = green
		q.add_child(branch)
		branch.position = p+Vector3.UP*height*(0.36+i*0.19)
		var cap = sphere(q,branch.position+Vector3.UP*height*0.11,Vector3(height*(0.44-i*0.075),height*0.13,height*(0.44-i*0.075)),snow_mat)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func food(parent: Node3D, id: String, p: Vector3, size: float) -> void:
	var resource_path = "res://assets/food/" + id + ".glb"
	if not ResourceLoader.exists(resource_path):
		return
	var packed = load(resource_path) as PackedScene
	if packed == null:
		return
	var item = packed.instantiate() as Node3D
	parent.add_child(item)
	var bounds = AABB()
	var found = false
	for m in item.find_children("*","MeshInstance3D",true,false):
		var local = item.global_transform.affine_inverse() * m.global_transform
		var bb = local * m.get_aabb()
		bounds = bounds.merge(bb) if found else bb
		found = true
	if found:
		var factor = size / maxf(0.001,maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z)))
		item.scale = Vector3.ONE * factor
		item.position = p - Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
	else:
		item.position = p

func workshop(q: Node3D, id: String, data: Dictionary) -> void:
	var length = float(data["ends"][0]["p"][0])
	if length < 2.0:
		return
	var center = length*0.5
	var names = {"bakeryTube":"BAKERY","chocolateKitchenTube":"CHOCOLATE KITCHEN","toyAssemblyTube":"TOY WORKSHOP","giftWrappingTube":"GIFT WRAPPING","gingerHouse":"GINGERBREAD HOUSE"}
	box(q,Vector3(center,-0.20,0),Vector3(length-0.22,0.24,2.7),timber)
	for side in [-1.0,1.0]:
		var roof = box(q,Vector3(center,1.88,side*0.64),Vector3(length-0.18,0.14,1.48),dough if id=="gingerHouse" else red)
		roof.rotation.x = side*0.43
		var cap = box(q,Vector3(center,1.99,side*0.64),Vector3(length-0.10,0.08,1.51),snow_mat)
		cap.rotation.x = side*0.43
		for i in range(10):
			var x = 0.30+(length-0.60)*i/9.0
			sphere(q,Vector3(x,1.59,side*1.31),Vector3.ONE*0.075,[red,warm,green][i%3])
		if id=="gingerHouse":
			for i in range(7):
				var x = 0.36+(length-0.72)*i/6.0
				box(q,Vector3(x,0.14,side*1.19),Vector3((length-0.72)/6.0,0.28,0.12),dough)
				box(q,Vector3(x,0.33,side*1.19),Vector3(0.055,0.07,0.15),snow_mat)
			for x in [0.30,length-0.30]:
				for j in range(8):
					sphere(q,Vector3(x,0.34+j*0.15,side*1.26),Vector3.ONE*0.11,red if j%2==0 else snow_mat)
	box(q,Vector3(center,2.21,0),Vector3(length-0.10,0.12,0.14),snow_mat)
	if id=="gingerHouse":
		box(q,Vector3(length*0.73,2.04,0.47),Vector3(0.28,0.57,0.28),dough)
		box(q,Vector3(length*0.73,2.34,0.47),Vector3(0.35,0.07,0.35),snow_mat)
	for x in [0.24,length-0.24]:
		for z in [-1.18,1.18]:
			box(q,Vector3(x,0.76,z),Vector3(0.13,1.62,0.13),timber)
		box(q,Vector3(x,1.28,0),Vector3(0.14,0.25,2.52),timber)
	for side in [-1.0,1.0]:
		var z = side*0.99
		for i in range(3):
			var x = 0.48 + (length-0.96)*(i+0.5)/3.0
			box(q,Vector3(x,0.33,z),Vector3((length-1.05)/3.0,0.65,0.46),timber)
			box(q,Vector3(x,0.68,z),Vector3((length-1.0)/3.0,0.08,0.53),dough)
			if id in ["bakeryTube","gingerHouse","chocolateKitchenTube"]:
				var stock = ["loaf","croissant","muffin","ginger-bread","cookie","bowl"] if id != "chocolateKitchenTube" else ["chocolate","chocolate-wrapper","cookie-chocolate","bowl","whisk","candy-bar"]
				for k in range(3):
					food(q,stock[(i*2+k)%stock.size()],Vector3(x+(k-1)*0.19,0.72,z),0.16)
			else:
				for k in range(3):
					box(q,Vector3(x+(k-1)*0.18,0.80,z),Vector3(0.15,0.16,0.16),[red,green,brass][k])
		for i in range(4):
			box(q,Vector3(0.55+(length-1.1)*i/3.0,1.56,z),Vector3(0.09,0.11,0.09),warm)
	var sign = Label3D.new()
	sign.text = names[id]
	sign.font_size = 52
	sign.pixel_size = 0.0035
	sign.rotation.y = -PI/2
	sign.position = Vector3(0.14,1.42,0)
	q.add_child(sign)
	if id == "bakeryTube" or id == "gingerHouse":
		var x = center
		var z = 1.38
		sphere(q,Vector3(x,0.41,z),Vector3(0.31,0.65,0.29),green)
		sphere(q,Vector3(x,0.92,z),Vector3(0.30,0.32,0.30),face_mat)
		for dx in [-0.065,0.065]:
			sphere(q,Vector3(x+dx,0.96,z-0.142),Vector3(0.028,0.034,0.02),dark)
		var cap = CylinderMesh.new()
		cap.top_radius = 0.0
		cap.bottom_radius = 0.17
		cap.height = 0.33
		var hat = MeshInstance3D.new()
		hat.mesh = cap
		hat.material_override = red
		q.add_child(hat)
		hat.position = Vector3(x,1.19,z)
		sphere(q,Vector3(x,1.37,z),Vector3(0.09,0.09,0.09),snow_mat)
		var roller = box(q,Vector3(x,0.81,1.0),Vector3(0.32,0.065,0.065),timber)
		var left = sphere(q,Vector3(x-0.18,0.80,1.0),Vector3(0.10,0.10,0.12),face_mat)
		var right = sphere(q,Vector3(x+0.18,0.80,1.0),Vector3(0.10,0.10,0.12),face_mat)
		sphere(q,Vector3(x,0.755,1.0),Vector3(0.31,0.06,0.32),dough)
		bakers.append({"roller":roller,"left":left,"right":right})

func add_springs(q: Node3D, data: Dictionary, has_original: bool = false) -> void:
	for stage in data.get("springStages",[]):
		var area = Area3D.new()
		area.position = vector(stage["c"])
		q.add_child(area)
		var shape = BoxShape3D.new()
		shape.size = vector(stage["h"])*2.0
		var col = CollisionShape3D.new()
		col.shape = shape
		area.add_child(col)
		area.body_entered.connect(func(body):
			if body is RigidBody3D and body.linear_velocity.y < 0.8 and not body.has_meta(str(area.get_instance_id())):
				body.set_meta(str(area.get_instance_id()),true)
				body.apply_central_impulse(Vector3.UP*maxf(0.0,2.4-body.linear_velocity.y)*body.mass))
		var p = vector(stage["c"])-Vector3.UP*0.5
		var candy = material([Color("c74764"),Color("53a47b"),Color("e2b04e")][int(stage["stage"])%3],0.3)
		if not has_original:
			sphere(q,p,Vector3(1.15,0.76,1.05),candy)

func launch(count: int) -> void:
	if pieces.is_empty():
		return
	clear_marbles()
	go_platform()
	launch_power = 0.42
	launch_aim = 0.0
	launch_z = 0.0
	launch_remaining = count
	launch_delay = 0.0
	spawn_payload()
	launch_remaining -= 1
	launch_delay = 0.28
	update_status()

func spawn_payload() -> void:
	if marbles.size() >= 16:
		return
	var b = RigidBody3D.new()
	b.mass = 0.1
	b.continuous_cd = true
	var pm = PhysicsMaterial.new()
	pm.friction = 0.16 if presents_mode else 0.12
	pm.bounce = 0.12
	b.physics_material_override = pm
	add_child(b)
	var z = launch_z
	if launch_remaining > 0:
		z = clampf(z+float(posmod(launch_serial,5)-2)*0.055,-0.64,0.64)
	launch_serial += 1
	b.global_position = Vector3(-7.60,5.0+RADIUS+0.015,z)
	var col = CollisionShape3D.new()
	var color = [Color("b73444"),Color("4b9678"),Color("c3a261"),Color("699cbb")][marbles.size()%4]
	var payload_mat = material(color,0.20 if not presents_mode else 0.65,0.20)
	if presents_mode:
		var shape = BoxShape3D.new()
		shape.size = Vector3(0.20,0.19,0.20)
		col.shape = shape
		box(b,Vector3.ZERO,shape.size,payload_mat)
		box(b,Vector3.ZERO,Vector3(0.044,0.193,0.204),brass)
		box(b,Vector3.ZERO,Vector3(0.204,0.193,0.044),brass)
	else:
		var shape = SphereShape3D.new()
		shape.radius = RADIUS
		col.shape = shape
		sphere(b,Vector3.ZERO,Vector3.ONE*RADIUS*2.0,payload_mat)
	b.add_child(col)
	var direction = Vector3(cos(launch_aim),0,sin(launch_aim))
	var power = clampf(launch_power,0.0,1.0)
	var speed = 3.2+4.8*power*power*(3.0-2.0*power)
	b.linear_velocity = direction*speed
	if not presents_mode:
		b.angular_velocity = direction.cross(Vector3.UP)*speed/RADIUS
	marbles.append(b)

func clear_marbles() -> void:
	launch_remaining = 0
	for b in marbles:
		if is_instance_valid(b):
			b.queue_free()
	marbles.clear()
	update_status()

func focus_port() -> void:
	if not open_ports.is_empty():
		var socket = open_ports[active_port]
		var direction = socket.basis.x.normalized()
		player = socket.origin-direction*1.65+Vector3.UP*0.12
		view_yaw = atan2(direction.z,direction.x)
		view_pitch = -0.16
		flying = true
		camera_mode = 0

func cycle_port() -> void:
	if open_ports.is_empty():
		return
	active_port = (active_port+1)%open_ports.size()
	camera_mode = 0
	focus_port()
	update_status()

func new_track() -> void:
	clear_marbles()
	for piece in pieces:
		piece.queue_free()
	pieces.clear()
	terminal_flags.clear()
	layout_ids.clear()
	layout_slopes.clear()
	layout_ports.clear()
	port_history.clear()
	bakers.clear()
	sockets = [Transform3D(Basis.IDENTITY,Vector3(-3,5,0))]
	open_ports = [sockets[0]]
	active_port = 0
	delivered = 0
	camera_mode = 0
	focus_port()
	save_layout()
	update_status()

func toggle_presents() -> void:
	presents_mode = not presents_mode
	update_status()

func toggle_auto() -> void:
	auto_mode = not auto_mode
	update_status()

func add_route_trigger(q: Node3D, id: String, data: Dictionary) -> void:
	var area = Area3D.new()
	q.add_child(area)
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	if id == "basket":
		var zone = data.get("zone",{})
		area.position = vector(zone.get("c",[0,0.12,0]))
		shape.size = vector(zone.get("h",[0.38,0.14,0.38]))*2.0
	else:
		area.position = Vector3(0.60,0.15,0)
		shape.size = Vector3(0.48,0.35,0.60)
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(func(body):
		if not body is RigidBody3D or body.has_meta(str(area.get_instance_id())):
			return
		body.set_meta(str(area.get_instance_id()),true)
		if id == "basket":
			delivered += 1
			marbles.erase(body)
			body.queue_free()
			update_status()
		else:
			var direction = q.global_basis.x.normalized()
			var speed = body.linear_velocity.dot(direction)
			if speed > 0.1:
				var target = maxf(speed,4.2) if id=="boost" else minf(speed,1.6)
				body.apply_central_impulse(direction*(target-speed)*body.mass))

func drag_view(relative: Vector2) -> void:
	view_yaw += relative.x*0.0045
	view_pitch = clampf(view_pitch-relative.y*0.0045,-1.35,1.35)
	follow = false
	camera_mode = 0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and event.index != joy_touch:
		drag_view(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer_down = event.pressed
	elif event is InputEventMouseMotion and pointer_down:
		drag_view(event.relative)

func route_heading(pos: Vector3, velocity: Vector3) -> Vector3:
	var best = 0.49
	var fallback = Vector3(velocity.x,0,velocity.z).normalized()
	var direction = fallback if fallback.length_squared()>0.01 else ride_direction
	for piece in pieces:
		if not is_instance_valid(piece):
			continue
		for pts in piece.get_meta("guide_world",[]):
			var count = pts.size()
			var stride = maxi(1,int(count/140))
			for i in range(0,count-1,stride):
				var a = pts[i]
				var b = pts[mini(count-1,i+stride)]
				var v = b-a
				if v.length_squared()<0.000001:
					continue
				var u = clampf((pos-a).dot(v)/v.length_squared(),0.0,1.0)
				var near = a+v*u
				var dist = pos.distance_squared_to(near)
				if dist < best:
					var forward = pts[mini(count-1,i+stride*3)]-pts[maxi(0,i-stride)]
					forward.y = 0.0
					if forward.length_squared()>0.001:
						best = dist
						direction = forward.normalized()
						if fallback.length_squared()>0.01 and direction.dot(fallback)<-0.4:
							direction = -direction
	return direction

func _process(delta: float) -> void:
	elapsed += delta
	if roll_held:
		roll_charge = minf(1.0,roll_charge+delta*0.8)
		roll_button.text = "%d%%" % int(roll_charge*100.0)
	elif is_instance_valid(roll_button):
		roll_button.text = "Roll"
	if camera_mode == 0:
		var direction = Vector3(cos(view_yaw),0,sin(view_yaw))
		var right = direction.cross(Vector3.UP)
		var move = movement
		if Input.is_physical_key_pressed(KEY_W): move.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S): move.y += 1.0
		if Input.is_physical_key_pressed(KEY_A): move.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D): move.x += 1.0
		player += (right*move.x-direction*move.y).limit_length(1.0)*delta*(2.8 if flying else 3.8)
		if player.x < -8.8 or player.x > -3.15 or absf(player.z)>2.05:
			flying = true
		if flying:
			player.y = clampf(player.y+height_axis*delta*2.4,0.25,16.0)
		else:
			player.y = 5.0
		player.x = clampf(player.x,-14.0,14.0)
		player.z = clampf(player.z,-13.5,13.5)
	if preview_dirty:
		update_preview()
	if is_instance_valid(ghost):
		ghost.visible = camera_mode == 0 and marbles.is_empty() and launch_remaining == 0
	if launch_remaining > 0:
		launch_delay -= delta
		if launch_delay <= 0.0:
			spawn_payload()
			launch_remaining -= 1
			launch_delay = 0.28
			update_status()
	for i in range(marbles.size()-1,-1,-1):
		var b = marbles[i]
		if not is_instance_valid(b):
			marbles.remove_at(i)
		elif b.global_position.y < 0.16 or b.global_position.length() > 150.0:
			b.queue_free()
			marbles.remove_at(i)
	if auto_mode and launch_remaining == 0 and marbles.is_empty() and not pieces.is_empty():
		launch(16)
	for a in bakers:
		if is_instance_valid(a["roller"]):
			var z = 1.0+0.12*sin(elapsed*3.0)
			for key in ["roller","left","right"]:
				a[key].position.z = z
	if camera_mode != 0 and not marbles.is_empty() and is_instance_valid(marbles[0]):
		var marble = marbles[0]
		var pos = marble.global_position
		var velocity = marble.linear_velocity
		var horizontal = Vector3(velocity.x, 0.0, velocity.z)
		guide_clock -= delta
		if guide_clock <= 0.0:
			guide_clock = 0.11
			guide_direction = route_heading(pos,velocity)
		if horizontal.length() > 0.25:
			var desired = guide_direction
			var blended = ride_direction.lerp(desired, 1.0-exp(-delta*5.0))
			if blended.length_squared() > 0.001:
				ride_direction = blended.normalized()
		var target = pos + ride_direction*1.6
		var view = pos - ride_direction*2.8 + Vector3.UP*1.1
		if camera_mode == 2:
			view = pos + Vector3.UP*0.24 + ride_direction*0.12
			target = pos + ride_direction*2.0 + Vector3.UP*0.15
		elif camera_mode == 3:
			view = pos - ride_direction*0.9 + Vector3.UP*3.0
			target = pos + ride_direction*0.9
		var weight = 1.0-exp(-delta*9.0)
		camera.position = camera.position.lerp(view,weight)
		var desired_look = (target-camera.position).normalized()
		if desired_look.length_squared() > 0.01:
			ride_look = ride_look.lerp(desired_look,1.0-exp(-delta*7.0)).normalized()
			if absf(ride_look.dot(Vector3.UP)) < 0.998:
				camera.look_at(camera.position+ride_look)
		return
	var direction = Vector3(cos(view_yaw)*cos(view_pitch),sin(view_pitch),sin(view_yaw)*cos(view_pitch))
	camera.position = camera.position.lerp(player+Vector3.UP*0.92,1.0-exp(-delta*16.0))
	camera.look_at(camera.position+direction)

func cycle_camera() -> void:
	camera_mode = (camera_mode+1)%4
	guide_clock = 0.0
	follow = camera_mode != 0
	status.text = "Camera: " + ["Walk / Fly", "Follow", "Onboard", "Overhead"][camera_mode]

func save_layout() -> void:
	if restoring:
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"version":2,"ids":layout_ids,"slopes":layout_slopes,"ports":layout_ports,"presents":presents_mode}))
	f.close()

func restore_layout() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or not (int(data.get("version",0)) in [1,2]):
		return false
	var ids = data.get("ids",[])
	var slopes = data.get("slopes",[])
	var saved_ports = data.get("ports",[])
	if not ids is Array or not slopes is Array or ids.size() != slopes.size() or ids.size() > 300:
		return false
	var known = {}
	for entry in catalogue:
		known[str(entry["id"])] = true
	for id in ids:
		if not known.has(str(id)):
			return false
	for slope in slopes:
		if not (slope is float or slope is int) or not is_finite(float(slope)):
			return false
	restoring = true
	clear_marbles()
	for piece in pieces:
		piece.queue_free()
	pieces.clear()
	terminal_flags.clear()
	layout_ids.clear()
	layout_slopes.clear()
	bakers.clear()
	sockets = [Transform3D(Basis.IDENTITY,Vector3(-3,5,0))]
	open_ports = [sockets[0]]
	port_history.clear()
	layout_ports.clear()
	active_port = 0
	presents_mode = bool(data.get("presents",false))
	for i in range(ids.size()):
		if open_ports.is_empty():
			break
		if saved_ports is Array and i < saved_ports.size():
			active_port = clampi(int(saved_ports[i]),0,open_ports.size()-1)
		selected_pitch_offset = clampf(float(slopes[i]),-0.25,0.25)
		place_route(str(ids[i]))
	restoring = false
	selected_pitch_offset = 0.0
	go_platform()
	follow = false
	update_status()
	return true
