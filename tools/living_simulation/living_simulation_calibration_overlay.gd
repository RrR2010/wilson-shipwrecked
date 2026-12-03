class_name LivingSimulationCalibrationOverlay
extends CanvasLayer

## Read-only operator UI. Only the existing pause/pace controls change execution.
const Labels = preload("res://tools/living_simulation/living_simulation_debug_labels.gd")
const Motion = preload("res://src/application/simulation/motion_port.gd")
const ALLOWED_SPEEDS: Array[float] = [0.0, 1.0, 4.0, 16.0]
const MAX_RECENT_TRANSITIONS := 12
const TEXT := Color("#eef3e8")
const MUTED := Color("#a9c0b9")
const MINT := Color("#8cd6ae")
const GOLD := Color("#edc17e")
const ALERT := Color("#ffa185")
enum Pane { NOW, INSPECT, TRACE }

var _simulation
var _speed_multiplier := 1.0
var _resume_speed := 1.0
var _previous_snapshot: Dictionary = {}
var _recent_transitions: Array[String] = []
var _pane := Pane.NOW
var _dock: PanelContainer
var _tabs: Array[Button] = []
var _pace_buttons: Array[Button] = []
var _pages: Array[ScrollContainer] = []
var _dock_title: Label
var _runtime_label: Label
var _action_title: Label
var _plan_label: Label
var _reason_label: Label
var _phase_label: Label
var _phase_meter: ProgressBar
var _health_label: Label
var _world_label: Label
var _needs: Dictionary = {}
var _latest_label: Label
var _trace_label: Label
var _recent_label: Label
var _inspector_picker: OptionButton
var _inspector_keys: Array[String] = []
var _object_world: Label
var _object_belief: Label
var _inventory: Label
var _beliefs: Label


func _ready() -> void:
	_simulation = get_parent()
	_build_ui()
	get_viewport().size_changed.connect(_layout)
	_layout()
	set_speed_multiplier(1.0)
	_set_pane(Pane.NOW)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_F3: set_diagnostics_visible(not visible)
		KEY_F4:
			if not visible:
				set_diagnostics_visible(true)
			_set_pane((_pane + 1) % _pages.size())
		KEY_P, KEY_SPACE: toggle_pause()
		_: return
	get_viewport().set_input_as_handled()


func set_diagnostics_visible(show: bool) -> void:
	visible = show
	_sync_world_labels()
	if visible:
		_refresh()


func _sync_world_labels() -> void:
	var projection = _simulation.get_node_or_null("WorldProjection")
	if projection != null:
		projection.set_diagnostics_visible(visible and _pane == Pane.INSPECT)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _dock.get_global_rect().has_point(event.position):
		return
	var camera := _simulation.get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		return
	var candidates: Array[String] = ["Wilson"]
	candidates.append_array(_inspector_keys)
	var best := ""
	var best_distance := 36.0
	for key in candidates:
		var anchor := _simulation.get_node_or_null(key) as Node3D
		if anchor == null or camera.is_position_behind(anchor.global_position):
			continue
		var distance := minf(
			camera.unproject_position(anchor.global_position).distance_to(event.position),
			camera.unproject_position(anchor.global_position + Vector3.UP * 1.2).distance_to(event.position))
		if distance < best_distance:
			best_distance = distance
			best = key
	if best != "":
		_inspector_picker.select(1 if best == "Wilson" else _inspector_keys.find(best) + 2)
		_set_pane(Pane.INSPECT)
		get_viewport().set_input_as_handled()


func _set_pane(index: int) -> void:
	if index < 0 or index >= _pages.size():
		return
	_pane = index
	for i in _pages.size():
		_pages[i].visible = i == index
		_tabs[i].set_pressed_no_signal(i == index)
	_layout()
	_sync_world_labels()
	if visible:
		_refresh()


func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var width := minf(clampf(viewport_size.x * 0.30, 285.0, 368.0), maxf(viewport_size.x - 24.0, 160.0))
	_dock.offset_left = -width - 12.0
	_dock.offset_right = -12.0
	_dock.offset_top = 12.0
	_dock.offset_bottom = minf(viewport_size.y - 12.0, 520.0 if _pane == Pane.NOW else 540.0)
	_dock_title.text = "WILSON  /  DEBUG" if width >= 315.0 else "DEBUG"
	_action_title.add_theme_font_size_override("font_size", 21 if width >= 315.0 else 19)


func toggle_pause() -> bool:
	return set_speed_multiplier(_resume_speed if is_zero_approx(_speed_multiplier) else 0.0)


func _exit_tree() -> void:
	var host = _simulation.get_node_or_null("GodotSimulationHost") if _simulation != null else null
	if host != null:
		host.set_physics_process(true)
	Engine.time_scale = 1.0


func set_speed_multiplier(multiplier: float) -> bool:
	if not ALLOWED_SPEEDS.has(multiplier):
		return false
	if multiplier > 0.0:
		_resume_speed = multiplier
	_speed_multiplier = multiplier
	Engine.time_scale = multiplier
	var host = _simulation.get_node_or_null("GodotSimulationHost")
	if host != null:
		host.set_physics_process(multiplier > 0.0)
	for i in _pace_buttons.size():
		_pace_buttons[i].set_pressed_no_signal(ALLOWED_SPEEDS[i] == multiplier)
	if visible:
		_refresh()
	return true


func speed_multiplier() -> float:
	return _speed_multiplier


func recent_transitions() -> Array[String]:
	return _recent_transitions.duplicate()


func _process(_delta: float) -> void:
	var data: Dictionary = _simulation.observation_snapshot()
	_observe_transitions(data)
	_previous_snapshot = data
	if visible:
		_render(data)


func _refresh() -> void:
	if _simulation != null and _runtime_label != null:
		_render(_simulation.observation_snapshot())


func _build_ui() -> void:
	_dock = PanelContainer.new()
	_dock.name = "CalibrationPanel"
	_dock.anchor_left = 1.0
	_dock.anchor_right = 1.0
	_dock.add_theme_stylebox_override("panel", _box(Color("#152723f3"), Color("#496b62"), 13, 12))
	add_child(_dock)
	var stack := _stack(_dock, 7)
	var top := _row(stack)
	_dock_title = _label(top, "WILSON  /  DEBUG", 14, MINT)
	_dock_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for multiplier in ALLOWED_SPEEDS:
		var button := _button(top, "Ⅱ" if multiplier == 0.0 else "%d×" % int(multiplier))
		button.tooltip_text = "Pausar (Espaço ou P)" if multiplier == 0.0 else "Velocidade %d×" % int(multiplier)
		button.custom_minimum_size.x = 30
		button.pressed.connect(set_speed_multiplier.bind(multiplier))
		_pace_buttons.append(button)
	_runtime_label = _label(stack, "", 13, MUTED)
	var tabs := _row(stack)
	for i in 3:
		var button := _button(tabs, ["Agora", "Inspecionar", "Rastro"][i])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_set_pane.bind(i))
		_tabs.append(button)
	var now := _page(stack, "NowPage")
	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", _box(Color("#253d35"), Color("#446658"), 9, 9))
	now.add_child(hero)
	var hero_inner := _stack(hero, 3)
	_label(hero_inner, "AGORA", 11, MINT)
	_action_title = _label(hero_inner, "", 21, TEXT)
	_plan_label = _label(hero_inner, "", 13, MUTED)
	_reason_label = _label(hero_inner, "", 13, GOLD)
	_phase_meter = _meter(hero_inner, MINT)
	_phase_label = _label(hero_inner, "", 12, MUTED)
	_health_label = _label(now, "", 13, ALERT)
	_label(now, "PRESSÕES DO WILSON   ·   maior = mais pressão", 11, MUTED)
	for key in ["hunger", "energy", "comfort", "stimulation"]:
		var row := _row(now)
		var name_label := _label(row, Labels.DRIVE[key], 13, TEXT)
		name_label.custom_minimum_size.x = 87
		var gauge := _meter(row, MINT)
		gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var value := _label(row, "", 12, MUTED)
		value.custom_minimum_size.x = 91
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_needs[key] = {"gauge": gauge, "label": value, "fill": gauge.get_theme_stylebox("fill")}
	_world_label = _label(now, "", 13, TEXT)
	_label(now, "ACABOU DE ACONTECER", 11, MINT)
	_latest_label = _label(now, "", 12, MUTED)

	var inspect := _page(stack, "InspectPage")
	_label(inspect, "Selecione um objeto aqui ou clique nele na ilha.", 13, MUTED)
	_inspector_picker = OptionButton.new()
	_inspector_picker.clip_text = true
	_inspector_picker.fit_to_longest_item = false
	_inspector_picker.theme = _control_theme()
	_inspector_picker.item_selected.connect(func(_id): _refresh())
	inspect.add_child(_inspector_picker)
	_label(inspect, "NO MUNDO   /   verdade da simulação", 11, MINT)
	_object_world = _label(inspect, "", 14, TEXT)
	_label(inspect, "PARA WILSON   /   crenças observadas", 11, GOLD)
	_object_belief = _label(inspect, "", 14, TEXT)
	_label(inspect, "ESTOQUE REAL   /   só locais com itens", 11, MINT)
	_inventory = _label(inspect, "", 13, TEXT)
	var raw := _button(inspect, "Mostrar crenças brutas")
	raw.pressed.connect(func():
		_beliefs.visible = raw.button_pressed
		_refresh())
	_beliefs = _label(inspect, "", 12, MUTED)
	_beliefs.hide()

	var trace := _page(stack, "TracePage")
	_label(trace, "DECISÃO E EXECUÇÃO", 11, MINT)
	_trace_label = _label(trace, "", 13, TEXT)
	_trace_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_label(trace, "ÚLTIMAS MUDANÇAS   /   mais recentes primeiro", 11, MINT)
	_recent_label = _label(trace, "", 13, MUTED)
	_label(stack, "F3  ocultar    F4  trocar aba    C  câmera", 11, MUTED)
	var inspectable := Labels.TARGETS.duplicate()
	inspectable.erase("Wilson")
	_sync_picker(inspectable)


func _page(parent: Control, page_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = page_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	_pages.append(scroll)
	var page := _stack(scroll, 6)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return page


func _box(color: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_top = pad
	style.content_margin_right = pad
	style.content_margin_bottom = pad
	style.content_margin_left = pad
	return style


func _control_theme() -> Theme:
	var theme := Theme.new()
	for type in ["Button", "OptionButton"]:
		theme.set_font_size("font_size", type, 13)
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_pressed_color", type, TEXT)
		theme.set_stylebox("normal", type, _box(Color("#233b34"), Color("#456358"), 6, 5))
		theme.set_stylebox("hover", type, _box(Color("#2e4d41"), MINT, 6, 5))
		theme.set_stylebox("pressed", type, _box(Color("#405e4e"), MINT, 6, 5))
	return theme


func _button(parent: Control, text: String) -> Button:
	var ctl := Button.new()
	ctl.text = text
	ctl.toggle_mode = true
	ctl.focus_mode = Control.FOCUS_NONE
	ctl.theme = _control_theme()
	parent.add_child(ctl)
	return ctl


func _stack(parent: Control, gap: int) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", gap)
	parent.add_child(stack)
	return stack


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	parent.add_child(row)
	return row


func _label(parent: Control, text: String, point_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _meter(parent: Control, color: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.show_percentage = false
	meter.custom_minimum_size.y = 5
	meter.max_value = 1.0
	meter.step = 0.001
	meter.add_theme_stylebox_override("background", _box(Color("#11251f"), Color("#1e3a31"), 4, 0))
	meter.add_theme_stylebox_override("fill", _box(color, color, 4, 0))
	parent.add_child(meter)
	return meter


func _render(data: Dictionary) -> void:
	var clock := _clock(float(data.get("simulation_time", -1.0)))
	var weather := Labels.weather(String(data.get("weather", "")))
	var pace := "Em pausa" if _speed_multiplier == 0.0 else "%d×" % int(_speed_multiplier)
	_runtime_label.text = "%s  ·  %s  ·  %s" % [clock, weather, pace]
	var action: Dictionary = data.get("active_action", {})
	var decision: Dictionary = _simulation.debug_decision_snapshot()
	match _pane:
		Pane.NOW: _render_now(data, action, decision)
		Pane.INSPECT: _render_inspector(data)
		Pane.TRACE: _render_trace(data, action, decision)


func _render_now(data: Dictionary, action: Dictionary, decision: Dictionary) -> void:
	var key := String(data.get("intention_key", ""))
	var plan := Labels.intent(key)
	var target := Labels.target(String(data.get("intention_target_node", "")), String(data.get("intention_target_key", "")))
	var motion := int(data.get("motion_status", -1))
	var active := not action.is_empty()
	var duration := float(action.get("duration", 0.0))
	var label := "Sem plano ativo" if key.is_empty() else "Preparando a próxima ação"
	if active:
		var kind := String(action.get("kind", ""))
		label = String(Labels.ACTIONS.get(kind, kind.replace("_", " ").capitalize()))
	elif not bool(data.get("live", false)):
		label = "Carregando a ilha…" if _simulation.boot_error().is_empty() else "Erro ao iniciar"
	elif motion == Motion.MotionStatus.MOVING and not key.is_empty():
		label = "Indo até: %s" % (target if not target.is_empty() else "destino do plano")
	elif not key.is_empty() and (motion == Motion.MotionStatus.BLOCKED or motion == Motion.MotionStatus.ROUTE_INVALID):
		label = "Caminho interrompido"
	elif not key.is_empty() and motion == Motion.MotionStatus.ARRIVED:
		label = "Chegou ao destino"
	_action_title.text = label
	_plan_label.visible = not key.is_empty()
	_plan_label.text = "Plano: %s" % plan + ("  ·  %s" % target if not target.is_empty() and not label.begins_with("Indo até:") else "")
	_reason_label.visible = not key.is_empty()
	_reason_label.text = "Por quê: %s" % Labels.reason(decision)
	_phase_meter.visible = active and duration > 0.0
	_phase_label.visible = active
	if active:
		var elapsed := float(action.get("elapsed", 0.0))
		var committed := bool(action.get("committed", false))
		var remaining := maxf(0.0, duration * float(action.get("commit_fraction", 1.0)) - elapsed)
		_phase_meter.value = clampf(elapsed / maxf(duration, 0.001), 0.0, 1.0)
		_phase_label.text = "Efeito aplicado · finalizando" if committed else ("Efeito previsto em %.1fs" % remaining)
	for drive in _needs:
		var row: Dictionary = _needs[drive]
		var bar: ProgressBar = row["gauge"]
		var value: Label = row["label"]
		var fill: StyleBoxFlat = row["fill"]
		var amount := float(data.get(drive, -1.0))
		var band := int(data.get(drive + "_band", -1))
		bar.value = maxf(0.0, amount)
		var ink := ALERT if band == 2 else (GOLD if band == 1 else MINT)
		if fill.bg_color != ink:
			fill.bg_color = ink
			fill.border_color = ink
		var rating: String = ["baixa", "alta", "urgente"][band] if band >= 0 and band <= 2 else ""
		value.text = "%d%% · %s" % [roundi(amount * 100.0), rating] if amount >= 0.0 else "—"
	var goal: int = _simulation.SHELTER_REQUIRED_CONTRIBUTIONS
	var progress := int(data.get("project_contributions", 0))
	var meals := int(data.get("grounded_consumptions", 0))
	var rests := int(data.get("grounded_rests", 0))
	var explored := int(data.get("grounded_explorations", 0))
	_world_label.text = "Cabana  %s\n%d refeições  ·  %d descansos  ·  %d explorações" % [
		"concluída" if progress >= goal else ("%d/%d" % [progress, goal]), meals, rests, explored]
	_health_label.visible = motion == Motion.MotionStatus.BLOCKED or motion == Motion.MotionStatus.ROUTE_INVALID or not _simulation.boot_error().is_empty()
	_health_label.text = _simulation.boot_error() if not _simulation.boot_error().is_empty() else "Rota do Wilson: %s" % Labels.motion(motion)
	_latest_label.text = "Ainda não houve mudanças." if _recent_transitions.is_empty() else "\n".join(_recent_transitions.slice(0, 2))


func _render_trace(data: Dictionary, action: Dictionary, decision: Dictionary) -> void:
	var lines: Array[String] = []
	lines.append("Passo %d · %s · %s" % [
		int(data.get("semantic_step", -1)), String(data.get("daylight_phase", "—")), Labels.weather(String(data.get("weather", "")))])
	lines.append("Intenção: %s" % String(data.get("intention_key", "")).replace(" ", ""))
	lines.append("Alvo: %s" % String(data.get("intention_target_key", "")))
	lines.append("Wilson: %s · Gerald: %s (%s)" % [
		Labels.motion(int(data.get("motion_status", -1))), Labels.motion(int(data.get("gerald_motion_status", -1))), String(data.get("gerald_mode", "—"))])
	if not action.is_empty():
		lines.append("Ação: %s (%.2fs / %.2fs)" % [String(action.get("kind", "")), float(action.get("elapsed", 0.0)), float(action.get("duration", 0.0))])
		lines.append("Marco do efeito: %d%% · %s" % [
			roundi(float(action.get("commit_fraction", 0.0)) * 100.0),
			"aplicado" if bool(action.get("committed", false)) else "pendente"])
	if not decision.is_empty():
		lines.append("")
		lines.append("Origem: %s · %s" % [String(decision.get("source", "")), String(decision.get("regime", ""))])
		lines.append("Pontuação da escolha: %.2f" % float(decision.get("score", 0.0)))
		lines.append("Base %.2f · saliência %.2f · crença %.2f\nUrgência %.2f · influência externa %+.2f" % [
			float(decision.get("base", 0.0)), float(decision.get("salience", 0.0)), float(decision.get("belief", 0.0)),
			float(decision.get("urgency", 0.0)), float(decision.get("bias", 0.0))])
		if not String(decision.get("claim", "")).is_empty():
			lines.append("Evidência: %s" % String(decision["claim"]))
	else:
		lines.append("Nenhuma seleção registrada para o plano atual.")
	_trace_label.text = "\n".join(lines)
	_recent_label.text = "Ainda não houve mudanças." if _recent_transitions.is_empty() else "\n".join(_recent_transitions)


func _sync_picker(objects: Dictionary) -> void:
	var keys: Array[String] = []
	for key in objects:
		keys.append(String(key))
	keys.sort_custom(func(a, b): return Labels.target(a).naturalnocasecmp_to(Labels.target(b)) < 0)
	if keys == _inspector_keys and _inspector_picker.item_count > 0:
		return
	var old_key := _picked_key()
	_inspector_keys = keys
	_inspector_picker.clear()
	_inspector_picker.add_item("Todos os objetos")
	_inspector_picker.add_item("Wilson")
	for key in keys:
		_inspector_picker.add_item(Labels.target(key))
	_inspector_picker.select(1 if old_key == "Wilson" else (keys.find(old_key) + 2 if keys.has(old_key) else 0))


func _picked_key() -> String:
	var index := _inspector_picker.selected
	if index == 1:
		return "Wilson"
	if index >= 2 and index - 2 < _inspector_keys.size():
		return _inspector_keys[index - 2]
	return ""


func _render_inspector(data: Dictionary) -> void:
	var objects: Dictionary = _simulation.debug_object_snapshot()
	_sync_picker(objects)
	var key := _picked_key()
	var stock: Dictionary = _simulation.debug_inventory_sidebar_snapshot()
	var group_name := ""
	if key == "Wilson":
		var state: Dictionary = _simulation.debug_wilson_snapshot()
		var parts: Array[String] = []
		for item in String(state.get("carried", "none")).split(", "):
			parts.append(String(Labels.ITEMS.get(item, item)))
		_object_world.text = "Carrega: %s" % (", ".join(parts) if parts != ["none"] else "nada")
		_object_belief.text = "%d crenças registradas. Plano: %s." % [int(state.get("belief_count", 0)), Labels.intent(String(data.get("intention_key", "")))]
		group_name = "Wilson"
	elif not key.is_empty():
		var object: Dictionary = objects.get(key, {})
		_object_world.text = _localized_readout(String(object.get("world", "unknown")))
		var knowledge: Array[String] = []
		for claim in object.get("beliefs", []):
			knowledge.append(Labels.belief(claim))
		_object_belief.text = "Ainda não sabe." if knowledge.is_empty() else "\n".join(knowledge)
		match key:
			"FoodPatch": group_name = "Food (near)"
			"FoodPatchFar": group_name = "Food (far)"
			"Shelter": group_name = "Shelter"
			"RestSpot": group_name = "RestSpot"
			"CuriositySpot": group_name = "Shipwreck relic"
			"SpyglassLocation": group_name = "Spyglass"
			"OpaqueChestLocation":
				group_name = "Opaque chest"
				_object_world.text = "Baú %s." % ("aberto" if bool(data.get("chest_open", false)) else "fechado")
				if not bool(data.get("chest_contents_known", false)):
					_object_belief.text += "\nWilson ainda não conhece o conteúdo."
	else:
		_object_world.text = "Frutas no mapa: %s" % str(data.get("food_quantity") if data.get("food_quantity") != null else "—")
		_object_belief.text = "Selecione um objeto para comparar o estado real com o que Wilson sabe."
	var entries: Array[String] = []
	for holder in stock.get("inventories", []):
		var name := String(holder.get("name", ""))
		if not group_name.is_empty() and group_name != name:
			continue
		var items: Array[String] = []
		for item in holder.get("items", []):
			var id := String(item.get("name", ""))
			items.append("%s ×%s" % [String(Labels.ITEMS.get(id, id)), str(item.get("quantity", 1))])
		if not items.is_empty():
			entries.append("%s: %s" % [String(Labels.INVENTORY.get(name, name)), ", ".join(items)])
	_inventory.text = "Sem itens no local selecionado." if entries.is_empty() and not group_name.is_empty() else ("Nenhum item registrado." if entries.is_empty() else "\n".join(entries))
	if _beliefs.visible:
		_beliefs.text = "\n".join(stock.get("beliefs", []))


func _localized_readout(raw: String) -> String:
	return raw.replace("qty=", "Quantidade: ").replace("held by Wilson", "Com Wilson").replace("present", "Presente").replace("unknown", "Ainda não sabe")


func _observe_transitions(data: Dictionary) -> void:
	if _previous_snapshot.is_empty():
		return
	var elapsed := float(data.get("simulation_time", -1.0))
	var old_key := String(_previous_snapshot.get("intention_key", ""))
	var new_key := String(data.get("intention_key", ""))
	var new_target := String(data.get("intention_target_node", ""))
	if not new_key.is_empty() and (old_key != new_key or new_target != String(_previous_snapshot.get("intention_target_node", ""))):
		var target := Labels.target(new_target)
		_add_event(elapsed, "Plano: " + Labels.intent(new_key) + (" → " + target if not target.is_empty() else ""))
	var changes := {
		"grounded_consumptions": "Wilson comeu.",
		"grounded_rests": "Wilson descansou.",
		"grounded_explorations": "Wilson examinou o naufrágio.",
	}
	for i in changes:
		var delta := int(data.get(i, 0)) - int(_previous_snapshot.get(i, 0))
		if delta > 0:
			_add_event(elapsed, changes[i] + (" (×%d)" % delta if delta > 1 else ""))
	var goal: int = _simulation.SHELTER_REQUIRED_CONTRIBUTIONS
	var before := int(_previous_snapshot.get("project_contributions", 0))
	var after := int(data.get("project_contributions", 0))
	if before < goal and after >= goal:
		_add_event(elapsed, "Cabana concluída.")
	elif after > before and (before == 0 or int(before / 25.0) != int(after / 25.0)):
		_add_event(elapsed, "Cabana em construção: %d/%d." % [after, goal])
	for flag in ["chest_open", "spyglass_held", "chest_item_held"]:
		if bool(data.get(flag, false)) and not bool(_previous_snapshot.get(flag, false)):
			_add_event(elapsed, {"chest_open":"Baú aberto.", "spyglass_held":"Wilson pegou a luneta.", "chest_item_held":"Wilson retirou um item do baú."}[flag])
	var weather := String(data.get("weather", ""))
	var old_weather := String(_previous_snapshot.get("weather", ""))
	if not weather.is_empty() and not old_weather.is_empty() and weather != old_weather:
		_add_event(elapsed, "Clima: %s → %s" % [Labels.weather(old_weather), Labels.weather(weather)])
	var motion := int(data.get("motion_status", -1))
	if motion != int(_previous_snapshot.get("motion_status", -1)) and motion in [Motion.MotionStatus.BLOCKED, Motion.MotionStatus.ROUTE_INVALID]:
		_add_event(elapsed, "Rota do Wilson: %s." % Labels.motion(motion))


func _add_event(time: float, text: String) -> void:
	_recent_transitions.push_front("%s  %s" % [_clock(time), text])
	if _recent_transitions.size() > MAX_RECENT_TRANSITIONS:
		_recent_transitions.resize(MAX_RECENT_TRANSITIONS)


func _clock(seconds: float) -> String:
	var n := maxi(0, int(seconds))
	return "—" if seconds < 0.0 else "%02d:%02d" % [int(n / 60.0), n % 60]
