class_name Street
extends Node2D
## The town street, shared by every act (doc/design_jakub.md, "Town layout"): ground, house fronts,
## street lamps, the hedge, the girl's window and the basement hatch. Each act's level instances
## street.tscn and adds its own NPCs, triggers, bounds and interiors on top, so a change to the
## town here shows up in every act. See scripts/outside/street/README.md.

## The girl's bedside lamp (a tentacle target; act 1's flicker signal).
@onready var bedside: Lamp = %Bedside
## The light that falls on the street when the girl's window is open.
@onready var girl_window_light: LightSource = %GirlWindowLight
## The old man's porch lamp.
@onready var porch: Lamp = %Porch
## Cover: crouch inside it to stay hidden from lights.
@onready var hedge: Control = %Hedge

# ---- west end (act 2): the doctor's clinic and the graveyard
## The doctor's lamp on the clinic wall (a spot light aimed right, down the street).
@onready var clinic_lamp: Lamp = %ClinicLamp
## The switch at the far end of the clinic lamp's light (tentacle target).
@onready var light_switch: TentacleTarget = %LightSwitch
## Cover between the light switch and the doctor's bench.
@onready var clinic_bushes: Control = %ClinicBushes
## The empty chair outside the clinic (act 2 hides it: its doctor brings his own).
@onready var bench: Control = %Bench
## Gravestones to hide behind, right of the first graveyard lamp.
@onready var lookout_graves: Control = %LookoutGraves
## Graveyard bushes to crawl along (was a low wall; the second lamp above them lights over them:
## ignores_cover). Act 2 draws you in front of them on the way to the last cinema.
@onready var grave_wall: Control = %GraveWall
## Tall graveyard lamp, too high for the tentacle from the gravestones.
@onready var grave_lamp_1: Lamp = %GraveLamp1
## Graveyard lamp above the wall.
@onready var grave_lamp_2: Lamp = %GraveLamp2

# ---- east end (act 3): the old man's garden and the park
## The old man's garden gate at the end of his fence (shown = closed).
@onready var garden_gate: CanvasItem = %GardenGate
## The gate's button on the old man's house wall (tentacle target).
@onready var gate_button: TentacleTarget = %GateButtonTarget
@onready var _gate_button_art: CanvasItem = %GateButton
## The park's lamps, west to east (ParkLamp0 is the lit one by the entrance).
@onready var park_lamps: Array[ParkLamp] = [%ParkLamp0, %ParkLamp1, %ParkLamp2, %ParkLamp3, %ParkLamp4, %ParkLamp5, %ParkLamp6]
## The bush under the trap lamp (act 3). The act 1/4 house interiors overlap the park and it draws
## above their walls, so those acts hide it.
@onready var trap_bush: CanvasItem = %TrapBush
## The kennel's drawing in the old man's garden (act 3: Buddy sits by it).  # martin
@onready var kennel_art: Node2D = $Kennel/Art
## The girl's house drawing (act 4: you go in by its front door, see girl_door_x()).  # martin
@onready var girl_house_art: RectArt = $GirlHouse/Art
## Where the front door's middle is across the house drawing (0 = its left edge, 1 = its
## right edge), measured on family_house_dark_window.png. Update it if the drawing changes.
const GIRL_DOOR_U := 0.694


# ---- the old man's house

const _HOUSE_DARK := preload("res://content/sprites/outside/objects/house_lights_of.png")
const _HOUSE_LIT := preload("res://content/sprites/outside/objects/house_lights_on.png")
## The window again, with see-through glass, drawn in front of whoever stands at it (z 1, the
## window region only): the old man is behind the window bars, the full drawing is behind him.
const _WINDOW_DARK := preload("res://content/sprites/outside/objects/house_transparent_window.png")
const _WINDOW_LIT := preload("res://content/sprites/outside/objects/house_lights_on_transparent_window.png")
@onready var _house_art: RectArt = %HouseArt
@onready var _window_front: RectArt = %OldManWindowFront.get_node("Art")
@onready var _house_window_light: LightSource = %OldManWindowLight


## Lights in the old man's house on/off: the lit drawing plus a soft (harmless) glow from its window.
func set_old_man_lights(on: bool) -> void:
	_house_art.texture = _HOUSE_LIT if on else _HOUSE_DARK
	_window_front.texture = _WINDOW_LIT if on else _WINDOW_DARK
	_house_window_light.enabled = on


# ---- the hatch (where the bogeyman takes what you bring) and the old man's garden gate

const _HATCH_STATES: Array[Texture2D] = [
	preload("res://content/sprites/outside/objects/outside/hatch_closed.png"),
	preload("res://content/sprites/outside/objects/outside/hatch_opened_medium.png"),
	preload("res://content/sprites/outside/objects/outside/hatch_opened_full.png"),
]
const _GATE_CLOSED := preload("res://content/sprites/outside/objects/outside/fence_gate_closed.png")
const _GATE_OPEN := preload("res://content/sprites/outside/objects/outside/fence_gate_opened.png")
@onready var _hatch_art: RectArt = %HatchArt
@onready var _gate_art: RectArt = %GateArt

## Off in a cutscene that draws its own hatch (its latch), so the street's isn't a second one.  # filip
@export var show_hatch := true


func _ready() -> void:
	if not show_hatch:
		(_hatch_art.get_parent() as CanvasItem).hide()


## World x of the hatch's centre.
func hatch_x() -> float:
	return (_hatch_art.get_parent() as Control).get_global_rect().get_center().x


## 0 = shut, 1 = lid lifted a little, 2 = wide open.
func set_hatch(state: int) -> void:
	_hatch_art.texture = _HATCH_STATES[clampi(state, 0, 2)]


## The gate's button: hidden and out of the tentacle's reach where the gate stays locked (act 1).
func set_gate_button_shown(on: bool) -> void:
	_gate_button_art.visible = on
	gate_button.visible = on
	gate_button.enabled = on


## Centre of the shut garden gate (seen edge-on its drawing is just one bar), in world x, for the
## levels' collision: the player stops right in front of it. The drawing is right-aligned in GardenGate.
func garden_gate_bar_x() -> float:
	const BAR_X := 1358.0  # the bar's centre on fence_gate_closed.png's canvas
	# martin: measured on the drawing itself, so the GateArt's own offset (379) counts too;
	# the old rect-based sum put the wall ~330 units left of the drawn post.
	var r := _gate_art.drawn_rect()
	var k := r.size.y / _gate_art.region.size.y
	return r.position.x + (BAR_X - _gate_art.region.position.x) * k


## World x of the girl's front door, read from the house drawing, so it follows the house.  # martin
func girl_door_x() -> float:
	var r := girl_house_art.drawn_rect()
	return r.position.x + r.size.x * GIRL_DOOR_U


## The garden gate's drawing: open or shut (act 3 swings it; the collision is the level's job).
func set_garden_gate_open(open: bool) -> void:
	_gate_art.texture = _GATE_OPEN if open else _GATE_CLOSED
	# Closed it's in front of the player and Buddy (like the fence, z 1); open it swings back
	# behind them, so you walk through in front of it.  # martin
	garden_gate.z_index = -1 if open else 1
