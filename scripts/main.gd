extends Control

class_name Main

var _pending_light_type: LightManager.LightType
var TorchUIScene := preload("res://scenes/torch_ui.tscn")
var LightSpellUIScene := preload("res://scenes/light_spell_ui.tscn")
var TransitionController := preload("res://scenes/transition_controller.tscn")
var _current_torch_ui: Node = null
var _transition_controller: Node2D = null

# UI References
var party_light_container: VBoxContainer
var settings_button: Button
var title_label: Label
var torch_tracker: Label
var light_torch_button: Button
var cast_light_spell_button: Button
var replace_dialog: ConfirmationDialog

# Settings panel references
var duration_spinbox: SpinBox
var units_option: OptionButton
var sound_checkbox: CheckBox
var close_button: Button
var apply_button: Button

func _ready() -> void:
	print("Main scene ready")
	
	# Main UI references
	torch_tracker = $MarginContainer/MainVBox/TorchTracker
	light_torch_button = $MarginContainer/MainVBox/HBoxContainer/LightTorchButton
	cast_light_spell_button = $MarginContainer/MainVBox/HBoxContainer/CastLightSpellButton
	party_light_container = $MarginContainer/MainVBox/PartyLight
	replace_dialog = $ReplaceLightSourceDialog
	title_label = $MarginContainer/MainVBox/TitleHeading

	# Settings panel references
	duration_spinbox = $SettingsPanel/ColorRect/PanelContainer/CenterContainer/SettingsVBox/DurationHBox/SpinBox
	units_option = $SettingsPanel/ColorRect/PanelContainer/CenterContainer/SettingsVBox/UnitsHBox/OptionButton
	sound_checkbox = $SettingsPanel/ColorRect/PanelContainer/CenterContainer/SettingsVBox/SoundHBox/CheckBox
	close_button = $SettingsPanel/ColorRect/PanelContainer/CenterContainer/SettingsVBox/ButtonsHBox/CloseButton
	apply_button = $SettingsPanel/ColorRect/PanelContainer/CenterContainer/SettingsVBox/ButtonsHBox/ApplyButton
	settings_button = $SettingsButton
	
	# Connect UI signals
	light_torch_button.pressed.connect(_on_light_torch_pressed)
	cast_light_spell_button.pressed.connect(_on_cast_light_spell_pressed)
	replace_dialog.confirmed.connect(_on_replace_light_confirmed)
	close_button.pressed.connect(_on_close_settings)
	apply_button.pressed.connect(_on_apply_settings)
	settings_button.pressed.connect(_on_settings_pressed)
	units_option.item_selected.connect(_on_units_changed)
	
	# Connect to LightManager signals
	LightManager.light_changed.connect(_on_light_changed)
	LightManager.light_warning.connect(_on_light_warning)
	LightManager.light_extinguished.connect(_on_light_extinguished)
	LightManager.light_timer_updated.connect(_on_light_timer_updated)

	torch_tracker.text = "Choose a light source for the party."
	print("Initial torch tracker text set.")
	
	# Setup transition controller (single instance)
	_setup_transition_controller()
	
	# Initialize settings panel
	_setup_settings_panel()

func _process(delta: float) -> void:
	# Let LightManager handle the timing and alerts
	LightManager.update_light(delta)

# ============================================================================
# Transition Controller Functions
# ============================================================================

func _setup_transition_controller() -> void:
	"""Create transition controller once at startup"""
	if _transition_controller:
		return
	
	_transition_controller = TransitionController.instantiate()
	add_child(_transition_controller)
	_transition_controller.fade_in()

func _play_transition(animation: String) -> void:
	"""Play a transition animation"""
	if not _transition_controller:
		return
	
	match animation:
		"fade_in":
			_transition_controller.fade_in()
		"fade_out":
			_transition_controller.fade_out()

func _play_transition_and_wait(animation: String) -> void:
	"""Play transition and wait for it to finish"""
	if not _transition_controller:
		return
	
	match animation:
		"fade_in":
			await _transition_controller.fade_in_and_wait()
		"fade_out":
			await _transition_controller.fade_out_and_wait()

# ============================================================================
# Torch UI Functions
# ============================================================================

func _spawn_torch_ui() -> void:
	"""Create visual representation of torch"""
	if _current_torch_ui:
		return
	
	match LightManager.party_light.type:
		LightManager.LightType.TORCH:
			_current_torch_ui = TorchUIScene.instantiate()
		LightManager.LightType.LIGHT_SPELL:
			_current_torch_ui = LightSpellUIScene.instantiate()
		_:
			_current_torch_ui = TorchUIScene.instantiate()
	
	party_light_container.add_child(_current_torch_ui)
	print("Torch UI spawned")

func _clear_torch_ui() -> void:
	"""Remove torch UI from scene"""
	if _current_torch_ui:
		_current_torch_ui.queue_free()
		_current_torch_ui = null
		print("Torch UI cleared")

# ============================================================================
# Light Button Handlers
# ============================================================================

func _on_light_torch_pressed() -> void:
	if LightManager.is_party_light_active():
		_pending_light_type = LightManager.LightType.TORCH
		replace_dialog.dialog_text = "The party already has a light source. Do you want to replace it with a torch?"
		replace_dialog.popup_centered()
	else:
		LightManager.light_torch()

func _on_cast_light_spell_pressed() -> void:
	if LightManager.is_party_light_active():
		_pending_light_type = LightManager.LightType.LIGHT_SPELL
		replace_dialog.dialog_text = "The party already has a light source. Do you want to replace it with a light spell?"
		replace_dialog.popup_centered()
	else:
		LightManager.cast_light_spell()

func _on_replace_light_confirmed() -> void:
	LightManager.replace_light_source(_pending_light_type)
	update_notifications("The party has replaced their light source.")

# ============================================================================
# LightManager Signal Handlers
# ============================================================================

func _on_light_changed(_light_data: Dictionary) -> void:
	"""Handle light state changes"""
	_update_party_display()
	# Only spawn torch UI when light becomes active
	if LightManager.party_light.active and not _current_torch_ui:
		_spawn_torch_ui()

func _on_light_warning(_percentage: float, message: String) -> void:
	"""Handle light warning thresholds"""
	update_notifications(message)
	play_alert_sound()

func _on_light_extinguished(message: String) -> void:
	"""Handle light extinguishment"""
	print("Light extinguished: " + message)
	update_notifications(message)
	_update_party_display()
	_clear_torch_ui()

func _on_light_timer_updated(remaining_seconds: float) -> void:
	"""Update UI with current light duration"""
	if LightManager.party_light.active:
		var time_string = TimeFormatter.format_time(remaining_seconds, GameSettings.default_units)
		torch_tracker.text = "Party has about " + time_string + " of " + LightManager.party_light.source_name.to_lower() + " left."

func _update_party_display() -> void:
	"""Update the main status label"""
	if LightManager.party_light.active:
		var time_string = TimeFormatter.format_time(LightManager.party_light.remaining_seconds, GameSettings.default_units)
		torch_tracker.text = "Party has about " + time_string + " of " + LightManager.party_light.source_name.to_lower() + " left."
	else:
		torch_tracker.text = "Party has no light source."

# ============================================================================
# Sound & Notification Functions
# ============================================================================

func play_alert_sound() -> void:
	if GameSettings.sound_alerts_enabled:
		AudioManager.play_sound_effect("alert")

func update_notifications(message: String) -> void:
	var notification_label = $Notifications
	notification_label.text = message
	notification_label.visible = true
	print("Notification: " + message)
	await get_tree().create_timer(5.0).timeout
	notification_label.visible = false

# ============================================================================
# Settings Panel Functions
# ============================================================================

func _on_settings_pressed() -> void:
	show_settings()

func _setup_settings_panel() -> void:
	GameSettings.load_settings()
	
	close_button.text = "Close"
	apply_button.text = "Apply"
	
	var duration_label = $SettingsPanel/ColorRect/PanelContainer/CenterContainer/SettingsVBox/DurationHBox/Label
	var units_label = $SettingsPanel/ColorRect/PanelContainer/CenterContainer/SettingsVBox/UnitsHBox/Label  
	var sound_label = $SettingsPanel/ColorRect/PanelContainer/CenterContainer/SettingsVBox/SoundHBox/Label
	
	duration_label.text = "Default Duration:"
	units_label.text = "Units:"
	sound_label.text = "Sound Alerts:"
	
	duration_spinbox.value = GameSettings.default_duration_minutes
	sound_checkbox.button_pressed = GameSettings.sound_alerts_enabled
	
	var unit_options = ["Minutes", "Turns", "Hours"]
	for i in range(unit_options.size()):
		if unit_options[i] == GameSettings.default_units:
			units_option.selected = i
			break

func show_settings() -> void:
	"""Show settings panel with fade transition"""
	var settings_panel = $SettingsPanel
	var color_rect = $SettingsPanel/ColorRect
	
	if party_light_container:
		party_light_container.visible = false
	
	if settings_panel:
		settings_panel.visible = true
		settings_panel.z_index = 10
	
	if color_rect:
		color_rect.visible = true
	
	# Fade in the settings panel
	await _play_transition_and_wait("fade_in")

func hide_settings() -> void:
	"""Hide settings panel with fade transition"""
	# Fade out first
	await _play_transition_and_wait("fade_out")
	
	var settings_panel = $SettingsPanel
	var color_rect = $SettingsPanel/ColorRect
	
	if party_light_container:
		party_light_container.visible = true
	if settings_panel:
		settings_panel.visible = false
	if color_rect:
		color_rect.visible = false
	
	# Fade back in to main scene
	await _play_transition_and_wait("fade_in")

func _on_close_settings() -> void:
	hide_settings()

func _on_apply_settings() -> void:
	var selected_unit = units_option.get_item_text(units_option.selected)
	GameSettings.update_settings(int(duration_spinbox.value), selected_unit, sound_checkbox.button_pressed)
	
	print("Settings applied - New torch duration: %d %s, Sound: %s" % [GameSettings.default_duration_minutes, GameSettings.default_units, GameSettings.sound_alerts_enabled])
	
	if LightManager.is_party_light_active():
		update_notifications("Settings saved. New duration (%d %s) will apply to next torch." % [GameSettings.default_duration_minutes, GameSettings.default_units])
	else:
		update_notifications("Settings saved. Next torch will last %d %s." % [GameSettings.default_duration_minutes, GameSettings.default_units])
	
	_update_party_display()
	hide_settings()

func _on_units_changed(index: int) -> void:
	var current_value = duration_spinbox.value
	var old_unit = GameSettings.default_units
	var new_unit = units_option.get_item_text(index)
	
	var minutes = 0.0
	match old_unit:
		"Minutes":
			minutes = current_value
		"Turns":
			minutes = current_value * 10
		"Hours":
			minutes = current_value * 60
		_:
			minutes = current_value
	
	var new_value = 0.0
	match new_unit:
		"Minutes":
			new_value = minutes
		"Turns":
			new_value = minutes / 10.0
		"Hours":
			new_value = minutes / 60.0
		_:
			new_value = minutes
	
	duration_spinbox.value = max(1.0, new_value)
	GameSettings.default_units = new_unit
