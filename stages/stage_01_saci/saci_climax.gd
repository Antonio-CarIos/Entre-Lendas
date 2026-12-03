class_name SaciClimax
extends HouseLevel
## Ladeira editável; cenário deriva da história, sem recompensas ao carregar.

const CITY: String = "res://stages/stage_01_saci/santa_teresa_map.tscn"
const ARRIVAL_Y: float = 480.0
const ENCOUNTER_Y: float = 432.0
const RETREAT_DISTANCE: float = 36.0

@export_enum("clean", "chaotic") var preview_state: String = "clean"
@export_file("*.tscn") var battle_scene: String = "res://stages/stage_01_saci/saci_turn_combat.tscn"

var _narrative: Stage01Narrative
var _arrival_offered: bool = false
var _encounter_declined: bool = false
var _gust_time: float = 0.0

@onready var _storm: Node2D = $YSortRoot/State_Chaotic/Furacao
@onready var _summit_barrier: CollisionShape2D = $SummitBarrier/CollisionShape2D


func _ready() -> void:
	_narrative = ClimaxInvestigationScript.create()
	super._ready()
	($Interactions/ReturnCity as DialogueInteractable).narrative = _narrative
	_hud.dialogue_context.conditions[&"climax.can_battle"] = _can_begin_battle
	_hud.dialogue_finished.connect(_on_dialogue_finished)
	WorldState.scene_transition.transition_finished.connect(_on_transition_finished)


func _exit_tree() -> void:
	AudioManager.set_ambience_gain(1.0)


func _process(delta: float) -> void:
	var strength: float = clampf((1200.0 - player.position.y) / 800.0, 0.0, 1.0)
	if _storm.is_visible_in_tree():
		AudioManager.set_ambience_gain(lerpf(0.35, 1.0, strength))
	var gusts: Node2D = $YSortRoot/State_Chaotic/SlopeWind
	gusts.visible = not AudioManager.preferences.reduced_effects
	if gusts.is_visible_in_tree() and not WorldState.scene_transition.is_transitioning:
		_gust_time = fposmod(_gust_time + delta, 2.0)
		for child: Node in gusts.get_children():
			var gust: Line2D = child as Line2D
			gust.position.y = -floorf(_gust_time * 8.0) * 2.0
			gust.modulate.a = lerpf(0.3, 0.8, strength)
	if player.position.y > 640.0:
		_arrival_offered = false
	_try_approach()


func _on_transition_finished(path: String) -> void:
	if path != scene_file_path or get_tree().current_scene != self:
		return
	# Recuperação usa as duas arestas legais: recuperação -> investigação -> clímax.
	# A segunda só ocorre após a chegada confirmada ao destino, nunca ao carregar F6.
	if WorldState.stage01.phase == &"scene_7_street_hub":
		WorldState.stage01.advance_to(&"scene_8_climax")


func _try_approach() -> void:
	if not _saci_blocks_summit() or get_tree().current_scene != self \
		or WorldState.scene_transition.is_transitioning or _hud.mode != GameplayHUD.ModalMode.NONE \
		or not player.movement_enabled or player.is_walking_scripted():
		return
	if not WorldState.stage01.has_event(&"intro_climax") and not _arrival_offered and player.position.y <= ARRIVAL_Y:
		_arrival_offered = _hud.start_dialogue(_narrative, &"climax.arrival")
		return
	if _encounter_declined:
		# Segurar a direção durante o recuo não conta como uma nova aproximação.
		if player.position.y > ENCOUNTER_Y and not Input.is_action_pressed(&"move_up"):
			_encounter_declined = false
		elif Input.is_action_just_pressed(&"move_up"):
			_encounter_declined = false
	if not _encounter_declined and player.position.y <= ENCOUNTER_Y:
		_hud.start_dialogue(_narrative, &"climax.encounter")


func _apply_map_visual_state(visual_state: StringName) -> void:
	var chaotic: bool = visual_state in [&"house_chaos", &"incomplete_recovery"] \
		if WorldState.stage01.active else preview_state == "chaotic"
	($YSortRoot/State_Organized as Node2D).visible = not chaotic
	($YSortRoot/State_Chaotic as Node2D).visible = chaotic
	_storm.visible = chaotic and (not WorldState.stage01.active or WorldState.stage01.phase == &"scene_8_climax")
	($Footprints as Node2D).visible = chaotic
	($ClimaxModulate as CanvasModulate).color = Color("9eaab8") if chaotic else Color("ffdfb3")
	var blocked: bool = _saci_blocks_summit()
	_summit_barrier.set_deferred(&"disabled", not blocked)
	_hud.set_exploration_hint("Aproxime-se do Saci. Ao sul, você pode voltar a Santa Teresa." if blocked \
		else "A rua ao sul leva de volta a Santa Teresa.")
	if not blocked:
		_encounter_declined = false
		if player.is_walking_scripted():
			player.walk_scripted(Vector2.ZERO)
	if not WorldState.stage01.active:
		_arrival_offered = false
	if is_instance_valid(_hud) and _hud.dialogue_session != null and _hud.dialogue_session.active \
		and WorldState.stage01.phase != &"scene_8_climax" \
		and String(_hud.dialogue_session.entry.id) in ["climax.arrival", "climax.encounter", "climax.begin_battle"]:
		_hud.dialogue_session.abort("climax_unavailable")


func _saci_blocks_summit() -> bool:
	return WorldState.stage01.active and _storm.visible


func _can_begin_battle() -> bool:
	return get_tree().current_scene == self and _saci_blocks_summit() \
		and ResourceLoader.exists(battle_scene, "PackedScene") \
		and not WorldState.scene_transition.is_transitioning


func _on_dialogue_finished(completed: bool, _reason: String) -> void:
	var id: StringName = _hud.dialogue_session.entry.id
	if id == &"climax.encounter":
		_retreat_from_saci()
	if not completed:
		if id == &"climax.begin_battle":
			_retreat_from_saci()
		return
	if id == &"climax.go_city":
		var next: StringName = &"incomplete_recovery" if WorldState.stage01.phase == &"scene_8_climax" else &""
		if not WorldState.scene_transition.open_map(self, CITY, &"FromClimax", next):
			_hud.show_notice("Não foi possível descer agora. Tente novamente.")
	elif id == &"climax.begin_battle":
		if _can_begin_battle():
			WorldState.checkpoint_before_battle()
			if WorldState.scene_transition.open_scene(self, battle_scene):
				return
		_retreat_from_saci()
		_hud.show_notice("O vento não abriu passagem. Você pode tentar novamente.")


func _retreat_from_saci() -> void:
	if _saci_blocks_summit() and not WorldState.scene_transition.is_transitioning:
		_encounter_declined = true
		player.walk_scripted(Vector2.DOWN * RETREAT_DISTANCE)
