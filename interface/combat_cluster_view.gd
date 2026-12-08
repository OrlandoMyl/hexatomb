extends Control

const FALLBACK_SKILL_ICON: Texture2D = preload("res://interface/assets/combat_cluster/icon_skill_1.png")

signal action_requested(action_id: StringName)
signal slot_assignment_requested(slot_id: StringName)

@export var rejection_sound: AudioStream
@export var ready_sound: AudioStream

@onready var _action_menu: Control = %ActionMenu
@onready var _button_basic: TextureButton = %BtnAtaqueBasico
@onready var _button_slot_1: TextureButton = %BtnSlot1
@onready var _button_slot_2: TextureButton = %BtnSlot2
@onready var _button_slot_3: TextureButton = %BtnSlot3
@onready var _rejection_player: AudioStreamPlayer = %SfxRecusa
@onready var _ready_player: AudioStreamPlayer = %SfxPronto
@onready var _combo_reward: Control = %ComboRewardPlaceholder
@onready var _combo_label: Label = %ComboRewardPlaceholder.get_node("Label") as Label
@onready var _second_queue_preview: Control = %SecondQueuePreview
@onready var _second_queue_slot_1: ColorRect = %SecondQueueSlot1
@onready var _second_queue_slot_2: ColorRect = %SecondQueueSlot2

var _buttons: Dictionary = {}
var _slot_parts: Dictionary = {}
var _slot_abilities: Dictionary = {
	&"slot_1": &"",
	&"slot_2": &"",
	&"slot_3": &"",
}
var _armed_abilities: Dictionary = {}
var _cooldown_by_ability: Dictionary = {}
var _feedback_tweens: Dictionary = {}
var _queue_tweens: Dictionary = {}


func _ready() -> void:
	_action_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons = {
		&"ataque_basico": _button_basic,
		&"slot_1": _button_slot_1,
		&"slot_2": _button_slot_2,
		&"slot_3": _button_slot_3,
	}
	_slot_parts = {
		&"slot_1": _criar_partes_slot(_button_slot_1),
		&"slot_2": _criar_partes_slot(_button_slot_2),
		&"slot_3": _criar_partes_slot(_button_slot_3),
	}

	for slot_id: StringName in _buttons:
		var button: TextureButton = _buttons[slot_id]
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.pressed.connect(_on_button_pressed.bind(slot_id))
		if slot_id != &"ataque_basico":
			_atualizar_visual_slot(slot_id)

	_rejection_player.stream = rejection_sound
	_ready_player.stream = ready_sound


func _criar_partes_slot(button: TextureButton) -> Dictionary:
	return {
		"icon": button.get_node("Icon") as TextureRect,
		"hint": button.get_node("SlotHint") as Label,
		"cooldown": button.get_node("CooldownBar") as TextureProgressBar,
		"flash": button.get_node("FlashOverlay") as TextureRect,
		"queue": button.get_node("QueueBorder") as Panel,
	}


func _on_button_pressed(button_id: StringName) -> void:
	_play_tap(_buttons[button_id])
	if button_id == &"ataque_basico":
		action_requested.emit(&"ataque_basico")
		return

	var ability_id: StringName = _slot_abilities.get(button_id, &"")
	if ability_id.is_empty():
		slot_assignment_requested.emit(button_id)
		return
	action_requested.emit(ability_id)


func set_slot_ability(slot_id: StringName, ability: Dictionary) -> void:
	if not _slot_parts.has(slot_id):
		push_warning("CombatCluster: slot desconhecido: %s" % slot_id)
		return
	var ability_id := StringName(ability.get("id", ""))
	_slot_abilities[slot_id] = ability_id
	_atualizar_visual_slot(slot_id, ability)


func get_slot_ability(slot_id: StringName) -> StringName:
	return StringName(_slot_abilities.get(slot_id, ""))


func _atualizar_visual_slot(slot_id: StringName, ability: Dictionary = {}) -> void:
	var parts: Dictionary = _slot_parts[slot_id]
	var ability_id: StringName = _slot_abilities[slot_id]
	var icon: TextureRect = parts["icon"]
	var hint: Label = parts["hint"]
	var button: TextureButton = _buttons[slot_id]

	if ability_id.is_empty():
		icon.texture = null
		icon.visible = false
		hint.visible = true
		button.tooltip_text = "Slot vazio - abra o Menu de Skills para atribuir uma habilidade."
		_set_cooldown_for_slot(slot_id, 0.0)
		_set_queue_for_slot(slot_id, false)
		return

	var texture: Texture2D = ability.get("icone") as Texture2D
	icon.texture = texture if texture != null else FALLBACK_SKILL_ICON
	icon.visible = true
	hint.visible = false
	button.tooltip_text = str(ability.get("nome", ability_id))
	_set_cooldown_for_slot(slot_id, float(_cooldown_by_ability.get(ability_id, 0.0)))
	_set_queue_for_slot(slot_id, _armed_abilities.has(ability_id))


func set_queued(action_id: StringName, queued: bool) -> void:
	if action_id == &"ataque_basico":
		return
	if queued:
		_armed_abilities[action_id] = true
	else:
		_armed_abilities.erase(action_id)
	for slot_id: StringName in _slots_for_ability(action_id):
		_set_queue_for_slot(slot_id, queued)


func set_cooldown(action_id: StringName, remaining_fraction: float) -> void:
	if action_id == &"ataque_basico":
		return
	var fraction := clampf(remaining_fraction, 0.0, 1.0)
	if fraction > 0.0:
		_cooldown_by_ability[action_id] = fraction
	else:
		_cooldown_by_ability.erase(action_id)
	for slot_id: StringName in _slots_for_ability(action_id):
		_set_cooldown_for_slot(slot_id, fraction)


func _slots_for_ability(ability_id: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for slot_id: StringName in _slot_abilities:
		if _slot_abilities[slot_id] == ability_id:
			result.append(slot_id)
	return result


func _set_queue_for_slot(slot_id: StringName, queued: bool) -> void:
	var border: Panel = _slot_parts[slot_id]["queue"]
	_stop_tween(_queue_tweens, slot_id)
	border.visible = queued
	if not queued:
		border.modulate.a = 1.0
		return

	border.modulate.a = 0.35
	var tween := create_tween().set_loops()
	tween.tween_property(border, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_SINE)
	tween.tween_property(border, "modulate:a", 0.35, 0.42).set_trans(Tween.TRANS_SINE)
	_queue_tweens[slot_id] = tween


func _set_cooldown_for_slot(slot_id: StringName, remaining_fraction: float) -> void:
	var bar: TextureProgressBar = _slot_parts[slot_id]["cooldown"]
	var fraction := clampf(remaining_fraction, 0.0, 1.0)
	bar.value = fraction * 100.0
	bar.visible = fraction > 0.0


func apply_action_state(action_id: String, state: String, progress: float, message: String = "") -> void:
	var ability_id := StringName(action_id)
	match state:
		"armed", "active":
			set_queued(ability_id, true)
		"cooldown":
			set_queued(ability_id, false)
			set_cooldown(ability_id, progress)
		"ready":
			set_queued(ability_id, false)
			play_ready(ability_id)
		"complete":
			set_queued(ability_id, false)
			set_cooldown(ability_id, 0.0)
		"blocked":
			set_queued(ability_id, false)
			play_rejection(ability_id)
			if not message.is_empty():
				push_warning("CombatCluster: " + message)
		"rejected":
			play_rejection(ability_id)
			if not message.is_empty():
				push_warning("CombatCluster: " + message)


func play_rejection(ability_id: StringName) -> void:
	var targets: Array[StringName] = _slots_for_ability(ability_id)
	if ability_id == &"ataque_basico":
		targets.append(&"ataque_basico")
	if targets.is_empty():
		return

	for button_id: StringName in targets:
		var button: TextureButton = _buttons[button_id]
		_stop_tween(_feedback_tweens, button_id)
		button.position = _button_home_position(button_id)
		button.scale = Vector2.ONE
		button.modulate = Color.WHITE

		var home := button.position
		var tween := create_tween()
		tween.tween_property(button, "position:x", home.x + 2.0, 0.035)
		tween.tween_property(button, "position:x", home.x - 2.0, 0.035)
		tween.tween_property(button, "position:x", home.x + 1.0, 0.03)
		tween.tween_property(button, "position:x", home.x, 0.03)
		tween.parallel().tween_property(button, "modulate", Color(1.0, 0.42, 0.42), 0.06)
		tween.tween_property(button, "modulate", Color.WHITE, 0.15)
		_feedback_tweens[button_id] = tween

	if rejection_sound != null:
		_rejection_player.play()


func play_ready(ability_id: StringName) -> void:
	for slot_id: StringName in _slots_for_ability(ability_id):
		var overlay: TextureRect = _slot_parts[slot_id]["flash"]
		overlay.visible = true
		overlay.modulate.a = 1.0
		var tween := create_tween()
		tween.tween_property(overlay, "modulate:a", 0.0, 0.16)
		tween.tween_callback(func() -> void: overlay.visible = false)

	if ready_sound != null and not _slots_for_ability(ability_id).is_empty():
		_ready_player.play()


func set_combo_preview(summary: String, preview_visible: bool) -> void:
	_combo_label.text = summary
	_combo_reward.visible = preview_visible


func set_second_queue_preview(queued_actions: int, unlocked: bool) -> void:
	_second_queue_preview.visible = unlocked
	_second_queue_slot_1.modulate.a = 1.0 if queued_actions > 0 else 0.25
	_second_queue_slot_2.modulate.a = 1.0 if queued_actions > 1 else 0.25


func _play_tap(button: TextureButton) -> void:
	var button_id: StringName = _button_id(button)
	_stop_tween(_feedback_tweens, button_id)
	button.position = _button_home_position(button_id)
	button.modulate = Color.WHITE
	button.scale = Vector2.ONE

	var tween := create_tween()
	tween.tween_property(button, "scale", Vector2(1.12, 1.12), 0.055).set_trans(Tween.TRANS_BACK)
	tween.tween_property(button, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK)
	_feedback_tweens[button_id] = tween


func _button_id(button: TextureButton) -> StringName:
	for button_id: StringName in _buttons:
		if _buttons[button_id] == button:
			return button_id
	return &""


func _button_home_position(button_id: StringName) -> Vector2:
	var button: TextureButton = _buttons[button_id]
	return Vector2(button.offset_left, button.offset_top)


func _stop_tween(tween_map: Dictionary, key: StringName) -> void:
	if tween_map.has(key):
		var tween: Tween = tween_map[key]
		if tween.is_running():
			tween.kill()
		tween_map.erase(key)
