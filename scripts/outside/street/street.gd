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
## The park's lamps, west to east (ParkLamp0 is the lit one by the entrance).
@onready var park_lamps: Array[ParkLamp] = [%ParkLamp0, %ParkLamp1, %ParkLamp2, %ParkLamp3, %ParkLamp4, %ParkLamp5, %ParkLamp6]
## The bush under the trap lamp (act 3). The act 1/4 house interiors overlap the park and it draws
## above their walls, so those acts hide it.
@onready var trap_bush: CanvasItem = %TrapBush


# ---- the old man's house

const _HOUSE_DARK := preload("res://content/sprites/outside/objects/house_lights_of.png")
const _HOUSE_LIT := preload("res://content/sprites/outside/objects/house_lights_on.png")
@onready var _house_art: RectArt = %HouseArt
@onready var _house_window_light: LightSource = %OldManWindowLight


## Lights in the old man's house on/off: the lit drawing plus a soft (harmless) glow from its window.
func set_old_man_lights(on: bool) -> void:
	_house_art.texture = _HOUSE_LIT if on else _HOUSE_DARK
	_house_window_light.enabled = on
