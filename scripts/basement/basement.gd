extends Node3D
## Cellar + shoggoth ATMOSPHERE DEMO (Martin's sandbox, throwaway).
##
## The whole cellar is built in code in _ready() from the @export values below,
## so basement.tscn is just this script. Tweak the exports in the Inspector,
## then press F6 (changes apply on the next run, not live in the editor).
## Floor, walls, ceiling, stair treads, landing, door and the broken planks use
## `plank_model`, stretched to fit. Everything else is still placeholder
## primitives. All wood uses wood.gdshader; switch `wood_style` live from the
## Remote inspector while running, or press T in game to cycle the styles.
## Flow: spawn behind the door -> walk down the stairs -> approach the pit ->
## light dies, eyes + tentacles -> dialog -> "Sacrifice item" -> light returns,
## tentacles recede -> walk back up -> [E] at the door -> exit_scene.
##
## Layout: the room is centred on the origin, floor at y = 0. The stairs leave
## through the middle of the north wall (-Z) and climb towards -Z to the door.

signal revealed
signal sacrificed(item: String)
signal exited
## An action (permanent effect) happened; the game should remember it for later meetings.
signal action_taken(tag: String)
## The endings (last meeting only). For now the game ends right after each;
## later a cutscene will play first.
## Good: the shoggoth retracts as usual, then this fires.
signal good_ending
## Neutral: it stays, "RUN" appears and the room rumbles; fires once you reach the door.
signal neutral_ending
## Bad: it stays enlarged and the player is frozen; fires after `bad_ending_hold`.
signal bad_ending

enum State { EXPLORE, REVEAL, DIALOG, CHOICE, CALMING, CALM, LEAVING, RUN, ENDED }
enum WoodStyle { OLD_OAK, FRESH_PINE, DARK_WALNUT, WEATHERED_GREY, DAMP_ROT }
enum CandleState { LIT, BLOWING, OUT, LIGHTING }
enum TentacleStyle { SLIMY_BLACK, PALE_FLESH, OILY, BRUISED, BIOLUMINESCENT }
enum LightKind { CHANDELIER, LANDING, ROOM }

const Story := preload("res://scripts/story/story_state.gd")
const WALL := 0.3  # wall thickness
const BOARD := 0.05  # plank thickness
const WOOD_SHADER := preload("res://content/shaders/basement/wood.gdshader")
const FLAME_SHADER := preload("res://content/shaders/basement/candle_flame.gdshader")
const TENTACLE_SHADER := preload("res://content/shaders/basement/tentacle_skin.gdshader")
const HANDWRITING_SHADER := preload("res://content/shaders/basement/handwriting.gdshader")
## Full-screen passes, applied in this order (each reads the previous one's
## result). "toggle" and the "params" values are export names; params map
## shader uniform -> export.
const POST_PASSES := [
	{"shader": preload("res://content/shaders/basement/post/post_grade.gdshader"), "toggle": "post_grade", "params": {
		"saturation": "grade_saturation", "temperature": "grade_temperature", "shadow_tint": "grade_shadow_tint",
		"highlight_tint": "grade_highlight_tint", "tint_strength": "grade_tint_strength",
		"contrast": "grade_contrast", "lift": "grade_lift"}},
	{"shader": preload("res://content/shaders/basement/post/post_silhouette.gdshader"), "toggle": "post_silhouette", "params": {
		"black_point": "silhouette_black", "white_point": "silhouette_white", "monochrome": "silhouette_monochrome",
		"fog_color": "silhouette_fog_color", "fog_amount": "silhouette_fog"}},
	{"shader": preload("res://content/shaders/basement/post/post_paint.gdshader"), "toggle": "post_paint", "params": {
		"levels": "paint_levels", "dither": "paint_dither", "ink": "paint_ink",
		"ink_threshold": "paint_ink_threshold", "ink_width": "paint_ink_width"}},
	{"shader": preload("res://content/shaders/basement/post/post_vignette.gdshader"), "toggle": "post_vignette", "params": {
		"strength": "vignette_strength", "softness": "vignette_softness", "edge_blur": "vignette_edge_blur",
		"haze": "vignette_haze", "aberration": "vignette_aberration"}},
	{"shader": preload("res://content/shaders/basement/post/post_grain.gdshader"), "toggle": "post_grain", "params": {
		"amount": "grain_amount", "size": "grain_size", "fps": "grain_fps", "shadow_bias": "grain_shadow_bias",
		"color_grain": "grain_color", "flicker": "grain_flicker", "scratches": "grain_scratches", "dust": "grain_dust"}},
]
## Starting points for the "Tentacle skin" exports; picking a style copies these in.
const TENTACLE_STYLES := {
	TentacleStyle.SLIMY_BLACK: {
		"name": "Slimy black", "skin_base_color": Color(0.03, 0.04, 0.03), "skin_tip_color": Color(0.12, 0.14, 0.09),
		"skin_roughness": 0.25, "skin_specular": 0.6, "skin_metallic": 0.0, "skin_wetness": 0.8,
		"skin_rim": 0.6, "skin_rim_tint": 0.3, "skin_backlight": Color(0.05, 0.08, 0.02),
		"skin_pattern_color": Color(0.0, 0.0, 0.0), "skin_pattern_strength": 0.3, "skin_pattern_scale": 6.0,
		"skin_pattern_veins": 0.0, "skin_bump": 0.4, "skin_glow_color": Color(0.2, 1.0, 0.6), "skin_glow": 0.0,
	},
	TentacleStyle.PALE_FLESH: {
		"name": "Pale flesh", "skin_base_color": Color(0.42, 0.3, 0.28), "skin_tip_color": Color(0.75, 0.56, 0.5),
		"skin_roughness": 0.45, "skin_specular": 0.5, "skin_metallic": 0.0, "skin_wetness": 0.5,
		"skin_rim": 0.3, "skin_rim_tint": 0.6, "skin_backlight": Color(0.55, 0.12, 0.08),
		"skin_pattern_color": Color(0.35, 0.05, 0.06), "skin_pattern_strength": 0.6, "skin_pattern_scale": 9.0,
		"skin_pattern_veins": 1.0, "skin_bump": 0.3, "skin_glow_color": Color(1.0, 0.3, 0.2), "skin_glow": 0.0,
	},
	TentacleStyle.OILY: {
		"name": "Oily", "skin_base_color": Color(0.02, 0.02, 0.035), "skin_tip_color": Color(0.1, 0.05, 0.15),
		"skin_roughness": 0.08, "skin_specular": 1.0, "skin_metallic": 0.35, "skin_wetness": 1.0,
		"skin_rim": 1.0, "skin_rim_tint": 1.0, "skin_backlight": Color(0.0, 0.0, 0.0),
		"skin_pattern_color": Color(0.15, 0.05, 0.25), "skin_pattern_strength": 0.4, "skin_pattern_scale": 4.0,
		"skin_pattern_veins": 0.0, "skin_bump": 0.15, "skin_glow_color": Color(0.5, 0.2, 1.0), "skin_glow": 0.0,
	},
	TentacleStyle.BRUISED: {
		"name": "Bruised", "skin_base_color": Color(0.12, 0.05, 0.12), "skin_tip_color": Color(0.38, 0.27, 0.3),
		"skin_roughness": 0.4, "skin_specular": 0.5, "skin_metallic": 0.0, "skin_wetness": 0.4,
		"skin_rim": 0.4, "skin_rim_tint": 0.5, "skin_backlight": Color(0.25, 0.05, 0.2),
		"skin_pattern_color": Color(0.05, 0.02, 0.08), "skin_pattern_strength": 0.8, "skin_pattern_scale": 8.0,
		"skin_pattern_veins": 0.0, "skin_bump": 0.6, "skin_glow_color": Color(0.6, 0.2, 0.8), "skin_glow": 0.0,
	},
	TentacleStyle.BIOLUMINESCENT: {
		"name": "Bioluminescent", "skin_base_color": Color(0.02, 0.04, 0.045), "skin_tip_color": Color(0.05, 0.1, 0.1),
		"skin_roughness": 0.2, "skin_specular": 0.6, "skin_metallic": 0.0, "skin_wetness": 0.7,
		"skin_rim": 0.5, "skin_rim_tint": 0.8, "skin_backlight": Color(0.0, 0.1, 0.08),
		"skin_pattern_color": Color(0.1, 0.5, 0.35), "skin_pattern_strength": 0.7, "skin_pattern_scale": 7.0,
		"skin_pattern_veins": 1.0, "skin_bump": 0.3, "skin_glow_color": Color(0.2, 1.0, 0.6), "skin_glow": 1.5,
	},
}
## Shader uniforms per style (see wood.gdshader). "name" is only for the on-screen label.
const WOOD_STYLES := {
	WoodStyle.OLD_OAK: {
		"name": "Old oak", "light_color": Color(0.55, 0.38, 0.22), "dark_color": Color(0.3, 0.19, 0.1),
		"ring_frequency": 9.0, "ring_distortion": 0.6, "grain_strength": 0.35, "plank_variation": 0.3,
		"rot_amount": 0.0, "roughness_value": 0.85,
	},
	WoodStyle.FRESH_PINE: {
		"name": "Fresh pine", "light_color": Color(0.86, 0.66, 0.4), "dark_color": Color(0.62, 0.4, 0.2),
		"ring_frequency": 5.0, "ring_distortion": 0.8, "grain_strength": 0.2, "plank_variation": 0.2,
		"rot_amount": 0.0, "roughness_value": 0.7,
	},
	WoodStyle.DARK_WALNUT: {
		"name": "Dark walnut", "light_color": Color(0.33, 0.2, 0.12), "dark_color": Color(0.13, 0.07, 0.04),
		"ring_frequency": 7.0, "ring_distortion": 0.5, "grain_strength": 0.3, "plank_variation": 0.25,
		"rot_amount": 0.0, "roughness_value": 0.6,
	},
	WoodStyle.WEATHERED_GREY: {
		"name": "Weathered grey", "light_color": Color(0.56, 0.53, 0.48), "dark_color": Color(0.26, 0.24, 0.22),
		"ring_frequency": 6.0, "ring_distortion": 0.9, "grain_strength": 0.6, "plank_variation": 0.35,
		"rot_amount": 0.0, "roughness_value": 0.95,
	},
	WoodStyle.DAMP_ROT: {
		"name": "Damp rot", "light_color": Color(0.34, 0.28, 0.18), "dark_color": Color(0.12, 0.1, 0.06),
		"ring_frequency": 8.0, "ring_distortion": 0.7, "grain_strength": 0.4, "plank_variation": 0.4,
		"rot_amount": 0.8, "roughness_value": 0.55,
	},
}

@export_group("Look")
## Can be changed while the game runs (Remote inspector, or T in game).
@export var wood_style := WoodStyle.OLD_OAK:
	set(value):
		wood_style = value
		if is_node_ready():
			_apply_wood_style()
## 0 = plank lit with the model's own normals, 1 = lit as if flat (no stripes
## from the dents). Can be changed while the game runs (Remote inspector).
@export_range(0.0, 1.0, 0.05) var normal_flatten := 1.0:
	set(value):
		normal_flatten = value
		for mat in _wood_mats:
			mat.set_shader_parameter("normal_flatten", value)
## Any scene with a MeshInstance3D; its mesh is normalised to a unit plank
## (longest side = length, shortest = thickness) and stretched to fit.
## Leave empty to use plain boxes.
@export var plank_model: PackedScene = preload("res://content/models/cellar/plank.glb")

@export_group("Room")
@export_range(4.0, 30.0, 0.5, "suffix:m") var room_width := 10.0  # along X
@export_range(4.0, 30.0, 0.5, "suffix:m") var room_depth := 10.0  # along Z
@export_range(2.2, 8.0, 0.1, "suffix:m") var room_height := 3.0
@export_range(0.1, 0.5, 0.01, "suffix:m") var plank_width := 0.25

@export_group("Stairs")
@export_range(2, 30) var step_count := 10
@export_range(0.1, 0.4, 0.01, "suffix:m") var step_rise := 0.25
@export_range(0.15, 0.6, 0.01, "suffix:m") var step_run := 0.3
@export_range(0.8, 3.0, 0.1, "suffix:m") var stair_width := 1.4
@export_range(0.8, 4.0, 0.1, "suffix:m") var landing_depth := 1.3  # flat bit behind the door

@export_group("Pit")
@export_range(0.5, 4.0, 0.1, "suffix:m") var pit_radius := 1.9
@export_range(0.0, 0.8, 0.05, "suffix:m") var pit_raggedness := 0.35  # how uneven the broken plank ends are
@export_range(0.5, 6.0, 0.1, "suffix:m") var pit_depth := 2.2  # how deep the eyes/tentacles start
@export_range(0, 20) var broken_plank_count := 6
@export_range(1.0, 10.0, 0.1, "suffix:m") var trigger_radius := 3.6  # distance from the pit centre that starts the scare

@export_group("Chandelier")
@export_range(0.2, 2.0, 0.05, "suffix:m") var chandelier_drop := 0.65  # below the ceiling
@export_range(0.15, 1.5, 0.05, "suffix:m") var chandelier_radius := 0.45
@export_range(0, 16) var candle_count := 6
@export var light_color := Color(1.0, 0.72, 0.4)
@export_range(0.0, 8.0, 0.1) var light_energy := 2.2
@export_range(2.0, 30.0, 0.5, "suffix:m") var light_range := 9.0

@export_group("Candles")
## Martin's candle (from the Unity jam): a "Candle" mesh with a "candle_wax"
## surface, plus a "Flame" quad on the wick.
@export var candle_model: PackedScene = preload("res://content/models/cellar/candle.glb")
@export_range(0, 12) var candle_group_count := 5  # each room group has one light (web build: ~8 lights max per object)
@export var candles_per_group := Vector2i(3, 7)
@export_range(0.3, 3.0, 0.05) var candle_size := 1.0
@export_range(0.3, 3.0, 0.05) var chandelier_candle_size := 0.8
# The rest can be tuned while running.
@export var flame_color := Color(1.0, 0.55, 0.18)
@export_range(0.0, 10.0, 0.1) var flame_energy := 3.0
@export_range(0.0, 1.0, 0.01) var calm_flicker := 0.25  # flicker before the gust; each group on its own rhythm
@export_range(0.0, 4.0, 0.05) var candle_light_energy := 0.9  # one light per room group
@export_range(0.5, 8.0, 0.1, "suffix:m") var candle_light_range := 3.5
@export_range(0.2, 3.0, 0.05, "suffix:s") var blowout_time := 1.0  # how long one candle fights the wind
@export_range(0.0, 4.0, 0.1, "suffix:s") var blowout_spread := 1.5  # how long the gust takes to cross the room

@export_group("Shoggoth")
@export var eye_color := Color(1.0, 0.75, 0.1)
## How strongly the eyes glow, the same for every colour: colours with more light
## in them, like yellow, get less emission than pure ones like red. 4.06 is the
## old glow of the red "suspicious" eyes. Doesn't change the pit light on the
## surroundings.
@export_range(0.0, 12.0, 0.01) var eye_glow := 4.06
@export_range(0, 60) var pit_eye_count := 16
## Martin's eye: objects "Eyeball" (gets the glowing eye colour) and "Slit"
## (gets black), 1 m radius, the slit on the -Z side (Blender +Y). Used for the
## pit eyes and the tentacle eyes. Empty = a code-built sphere eye.
@export var eye_model: PackedScene = preload("res://content/models/cellar/eye.glb")
@export_range(0, 40) var floor_tentacle_count := 12
@export_range(0, 20) var pit_tentacle_count := 7
@export_range(0.5, 5.0, 0.1, "suffix:m") var floor_tentacle_length := 2.1
@export_range(0.5, 6.0, 0.1, "suffix:m") var pit_tentacle_length := 3.2
## Hidden extra tentacles / pit eyes built at start, as a fraction of the counts
## above: the most that effects can add (1 = up to twice as many).
@export_range(0.0, 3.0, 0.05) var tentacle_reserve := 1.0
@export_range(0.0, 3.0, 0.05) var eye_reserve := 1.0
## Seconds for one tentacle to emerge/retract when effects change the count.
@export_range(0.2, 6.0, 0.1, "suffix:s") var tentacle_appear_time := 1.6

@export_group("Tentacle motion")
## Rigged tentacle: one bone chain, straight along +Y, base at the origin.
@export var tentacle_model: PackedScene = preload("res://content/models/cellar/tentacle.glb")
# Everything below is read every frame, so it can be tuned live (Remote inspector).
@export_range(0.2, 3.0, 0.05) var tentacle_thickness := 1.0  # x the model's radius
@export_range(0.0, 720.0, 5.0, "suffix:°") var curl := 300.0  # total bend, mostly near the tip
@export_range(0.5, 6.0, 0.1) var curl_focus := 2.5  # higher = curl only at the very tip
@export_range(0.0, 1.0, 0.05) var curl_breathing := 0.35  # slow curling/uncurling
@export_range(0.0, 4.0, 0.05) var curl_spiral := 1.2  # how much the curl twists into 3D
@export_range(0.0, 180.0, 1.0, "suffix:°") var wave := 70.0  # side-to-side motion along the length
@export_range(0.0, 4.0, 0.05) var wave_speed := 0.8
@export_range(0.2, 4.0, 0.1) var waves_along := 1.3  # wave count along one tentacle
@export_range(0.0, 2.0, 0.05) var twist_speed := 0.2  # how fast the curl direction rotates
@export_range(0.0, 80.0, 1.0, "suffix:°") var lean := 25.0  # tilt away from straight up
@export_range(0.0, 1.0, 0.05) var reach := 0.3  # bend toward the player
@export_range(0.0, 1.0, 0.05) var variance := 0.5  # how differently each tentacle moves
@export_range(0.2, 5.0, 0.1, "suffix:s") var retreat_time := 1.6  # one tentacle's pull back into the void
@export_range(0.0, 6.0, 0.1, "suffix:s") var retreat_spread := 2.0  # window in which they start pulling back
@export_range(0.0, 3.0, 0.05) var retreat_thrash := 1.0  # extra writhing while being pulled
@export_range(0.0, 1.0, 0.05) var retreat_stutter := 0.4  # share that tug, slip back, then get yanked
@export_range(0.0, 1.0, 0.05) var retreat_freeze := 0.3  # 0 = keep writhing while pulled, 1 = shape freezes so the tip traces an exact path
## Pit tentacles start on a ring this far out (x pit radius), so they look
## like they come from a huge body rather than one point. Set at start.
@export_range(0.2, 1.0, 0.05) var pit_tentacle_ring := 0.9

@export_group("Tentacle skin")
## Picking a style copies its values into the settings below (Y in game cycles).
@export var tentacle_style := TentacleStyle.SLIMY_BLACK:
	set(value):
		tentacle_style = value
		var style: Dictionary = TENTACLE_STYLES[value]
		for key: String in style:
			if key != "name":
				set(key, style[key])
		if _prompt:
			_show_prompt("Tentacles: %s   [Y] next" % style.name, 2.5)
# Read every frame, so they can be tuned while running.
@export var skin_base_color := Color(0.03, 0.04, 0.03)
@export var skin_tip_color := Color(0.12, 0.14, 0.09)
@export_range(0.0, 1.0, 0.01) var skin_roughness := 0.25
@export_range(0.0, 1.0, 0.01) var skin_specular := 0.6
@export_range(0.0, 1.0, 0.01) var skin_metallic := 0.0
@export_range(0.0, 1.0, 0.01) var skin_wetness := 0.8  # sharp wet highlight on top
@export_range(0.0, 1.0, 0.01) var skin_rim := 0.6  # bright edges
@export_range(0.0, 1.0, 0.01) var skin_rim_tint := 0.3  # 0 = white edges, 1 = skin-coloured
@export var skin_backlight := Color(0.05, 0.08, 0.02)  # light shining through thin parts
@export var skin_pattern_color := Color(0.0, 0.0, 0.0)
@export_range(0.0, 1.0, 0.01) var skin_pattern_strength := 0.3
@export_range(1.0, 30.0, 0.5) var skin_pattern_scale := 6.0
@export_range(0.0, 1.0, 0.01) var skin_pattern_veins := 0.0  # 0 = blotches, 1 = veins
@export_range(0.0, 2.0, 0.05) var skin_bump := 0.4
@export var skin_glow_color := Color(0.2, 1.0, 0.6)
@export_range(0.0, 5.0, 0.05) var skin_glow := 0.0  # the pattern glows in the dark

@export_group("Post-processing")
# Five full-screen passes, each with its own toggle; all adjustable while
# running. P in game switches all of them off/on for comparison.
@export var post_grade := true  # 1. cold, muted colours
@export_range(0.0, 1.0, 0.01) var grade_saturation := 0.45
@export_range(-1.0, 1.0, 0.01) var grade_temperature := -0.4  # negative = colder
@export var grade_shadow_tint := Color(0.35, 0.45, 0.6)
@export var grade_highlight_tint := Color(0.85, 0.92, 1.0)
@export_range(0.0, 1.0, 0.01) var grade_tint_strength := 0.35
@export_range(0.5, 2.0, 0.01) var grade_contrast := 1.1
@export_range(0.0, 0.3, 0.005) var grade_lift := 0.03  # faded blacks
@export var post_silhouette := false  # 2. crushed blacks, foggy highlights
@export_range(0.0, 0.5, 0.01) var silhouette_black := 0.06
@export_range(0.5, 1.0, 0.01) var silhouette_white := 0.9
@export_range(0.0, 1.0, 0.01) var silhouette_monochrome := 0.0
@export var silhouette_fog_color := Color(0.7, 0.74, 0.78)
@export_range(0.0, 1.0, 0.01) var silhouette_fog := 0.25
@export var post_paint := false  # 3. posterize + ink outlines
@export_range(2.0, 32.0, 1.0) var paint_levels := 8.0
@export_range(0.0, 1.0, 0.01) var paint_dither := 0.5
@export_range(0.0, 1.0, 0.01) var paint_ink := 0.6
@export_range(0.01, 1.0, 0.01) var paint_ink_threshold := 0.2
@export_range(0.5, 4.0, 0.1) var paint_ink_width := 1.0
@export var post_vignette := true  # 4. dark, blurred edges + haze
@export_range(0.0, 1.0, 0.01) var vignette_strength := 0.55
@export_range(0.0, 1.0, 0.01) var vignette_softness := 0.55
@export_range(0.0, 5.0, 0.1) var vignette_edge_blur := 1.5
@export_range(0.0, 1.0, 0.01) var vignette_haze := 0.2
@export_range(0.0, 0.01, 0.0005) var vignette_aberration := 0.0015
@export var post_grain := true  # 5. film grain, flicker, scratches, dust
@export_range(0.0, 0.5, 0.005) var grain_amount := 0.1
@export_range(1.0, 6.0, 0.1) var grain_size := 1.5
@export_range(1.0, 60.0, 1.0) var grain_fps := 24.0
@export_range(0.0, 1.0, 0.01) var grain_shadow_bias := 0.6
@export_range(0.0, 1.0, 0.01) var grain_color := 0.0
@export_range(0.0, 0.2, 0.005) var grain_flicker := 0.03
@export_range(0.0, 1.0, 0.01) var grain_scratches := 0.0
@export_range(0.0, 1.0, 0.01) var grain_dust := 0.0

@export_group("Handwriting")
# Martin's handwritten line, shown/hidden with H, independent of the demo
# dialog. Everything below can be changed while running.
## Versions of the line to compare (e.g. different lettering); J cycles them.
@export var handwriting_styles: Array[Texture2D] = [
	preload("res://content/sprites/cellar/handwriting/shoggoth_line_01.png"),
	preload("res://content/sprites/cellar/handwriting/shoggoth_line_01_caps.png"),
]
@export var handwriting_style := 0  # index into handwriting_styles
@export_range(0.0, 10.0, 0.1, "suffix:s") var handwriting_fade_time := 2.5  # transition in and out
@export_range(0.0, 1.0, 0.01) var handwriting_wipe := 0.6  # 0 = fade, 1 = written left to right
@export_range(0.1, 1.0, 0.01) var handwriting_width := 0.6  # x screen width
@export var handwriting_position := Vector2(0.5, 0.4)  # centre, as a fraction of the screen
@export_range(0.0, 3.0, 0.05) var handwriting_brightness := 1.3
@export var handwriting_ink_color := Color(0.75, 0.1, 0.08)
@export_range(0.0, 1.0, 0.01) var handwriting_ink_tint := 0.0  # 0 = real ink colour
@export_range(0.0, 4.0, 0.1) var handwriting_edge_soften := 1.0  # smooths jagged edges
@export var handwriting_glow_color := Color(1.0, 0.3, 0.15)
@export_range(0.0, 3.0, 0.05) var handwriting_glow := 0.8
@export_range(1.0, 32.0, 0.5) var handwriting_glow_radius := 8.0
@export_range(0.0, 1.0, 0.01) var handwriting_halo := 0.5  # dark halo for contrast
@export_range(0.0, 1.0, 0.01) var handwriting_pulse := 0.15

@export_group("Atmosphere")
@export_range(0.0, 1.0, 0.01) var ambient_lit := 0.22  # ambient light while the chandelier burns
@export_range(0.0, 0.2, 0.005) var ambient_dark := 0.01  # ambient light after it dies
@export_range(0.0, 0.2, 0.005) var fog_density := 0.04

@export_group("Player")
@export_range(0.5, 6.0, 0.1, "suffix:m/s") var walk_speed := 2.2
## Metres walked between wooden footsteps (content/sfx/footsteps/wood_NN, like the outside player indoors).
@export_range(0.2, 2.0, 0.05, "suffix:m") var step_length := 0.75
@export_range(1.0, 2.0, 0.05, "suffix:m") var eye_height := 1.6
@export var mouse_sensitivity := 0.0021  # filip: a little lower (was 0.0025)
## When the shoggoth wakes, the view turns to this point (pit centre, this far
## below the floor) and stays there until the monologue ends.
@export_range(0.0, 5.0, 0.1, "suffix:m") var gaze_depth := 0.6
@export_range(0.1, 4.0, 0.1, "suffix:s") var gaze_turn_time := 1.2

@export_group("Sound")
## The shoggoth's looping sound channels, mixed by mood
## (scripts/shoggoth_sound/README.md). Its "asleep" mood plays until the
## shoggoth wakes; emotions whose tag matches a sound mood fade it in and out
## with the effect. Empty = no shoggoth sound.
@export var soundscape_scene: PackedScene = preload("res://scenes/shoggoth_sound/shoggoth_soundscape.tscn")
## Seconds for the sound to go from asleep to awake when the shoggoth wakes.
@export_range(0.1, 10.0, 0.1, "suffix:s") var sound_wake_time := 3.0
## Seconds for the sound to settle back to asleep when it calms down.
@export_range(0.1, 10.0, 0.1, "suffix:s") var sound_sleep_time := 5.0
## Loop that plays while the room shakes: as loud as the strongest of the
## camera jolts (waking, sacrifice, retreat) and the effects' `rumble`.
## Silent when nothing shakes. Empty = no rumble sound.
@export var rumble_sound: AudioStream = preload("res://content/sfx/shoggoth/rumble.ogg")
## Volume of the rumble at full shaking.
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var rumble_volume_db := 0.0

@export_group("Debug")
## Enables the debug keys (F3 H J T Y P 1-9). F6 toggles it while running.
@export var debug_keys := false

@export_group("Story")
## Where the door leads. Empty = follow the story: the act this meeting demanded
## the item for, or the main menu after the ending (scripts/story/story_state.gd).
@export_file("*.tscn") var exit_scene := ""
## Bad ending: seconds the frozen player watches the shoggoth before `bad_ending` fires.
@export_range(0.0, 15.0, 0.5, "suffix:s") var bad_ending_hold := 4.0
## Neutral ending: how hard the room shakes while you run (like an effect's `rumble`).
@export_range(0.0, 1.0, 0.05) var run_rumble := 0.7
## The game over screen each ending leads to (scripts/game_over/README.md).
@export_file("*.tscn") var good_ending_scene := "res://scenes/game_over/good_ending.tscn"
@export_file("*.tscn") var neutral_ending_scene := "res://scenes/game_over/neutral_ending.tscn"
@export_file("*.tscn") var bad_ending_scene := "res://scenes/game_over/bad_ending.tscn"

@export_group("Monologue (playtest)")
## The settings below marked "playtest" are used only while `playtest` is on and
## the game runs from the editor. Otherwise the story state
## (scripts/story/story_state.gd) decides the meeting, the items and the past
## actions; started directly (F5/F6 or an exported build) that is meeting 1.
## Use the playtest settings (meeting, brought_real_*, past_actions) instead of
## the story when the game starts here. Editor runs only; exported builds always
## play the story.
@export var playtest := false
## All the shoggoth's lines: open the .tres to edit or add bubbles.
@export var monologue: ShoggothMonologue = preload("res://content/cellar/shoggoth_monologue.tres")
## Which meeting plays when you approach the pit.
@export_range(1, 5) var meeting := 2
## What you brought to each meeting (on = the real thing, off = the fake).
## The ending at meeting 5 depends on how many fakes these add up to.
@export var brought_real_book := true
@export var brought_real_skeleton := true
@export var brought_real_dog := true
@export var brought_real_girl := true
## Actions (permanent effects) that already happened in earlier meetings, by tag,
## e.g. "grow_tentacles". They are in place from the start.
@export var past_actions := PackedStringArray()

var _state := State.EXPLORE
var _ending_rumble := 0.0  # neutral ending's shaking, tweened in; joins the effects' rumble
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _light := 1.0  # average candle brightness, 0..1
var _eye_amt := 0.0  # pit eyes, 0..1 (tweened)
var _tent_amt := 0.0  # tentacles, 0..1 (tweened)
var _shake := 0.0
var _look_skip := 0  # mouse motion events to ignore right after the mouse gets captured  # filip
var _was_captured := false
var _prompt_time := 0.0
var _post: Array[Dictionary] = []  # {rect, copy, mat, def} per pass
var _post_bypass := false  # P: all passes off for comparison
var _handwriting: TextureRect
var _handwriting_mat: ShaderMaterial
var _handwriting_shown := false  # H toggles this; the reveal follows it over handwriting_fade_time
var _handwriting_reveal := 0.0
var _sound: Node  # the soundscape (shoggoth_soundscape.gd), or null
var _rumble_player: AudioStreamPlayer
var _rumble_level := 0.0  # smoothed 0..1
var _step_dist := 0.0  # metres walked since the last footstep
var _effects: Array[Dictionary] = []  # one per started copy: {effect: ShoggothEffect, w: 0..1 strength, target: 0 or 1}
var _fx := {}  # the combined effect values this frame, see _update_effects()
var _base_tentacles := 0  # tentacles shown with no effects; the rest are the reserve
var _tentacle_order: Array[int] = []  # base (shuffled) then reserve (shuffled): the first N are out
var _base_eyes := 0
var _eye_order: Array[int] = []  # pit eye indices into _eyes, same idea
var _debug_shown := false  # F3 debug toggle
var _debug_busy := false

# Derived layout, computed from the exports in _ready().
var _hw := 0.0  # half room width
var _hd := 0.0  # half room depth
var _top_y := 0.0  # landing height
var _stairs_z0 := 0.0  # where the stairs meet the landing
var _door_z := 0.0  # the door wall

var _player: CharacterBody3D
var _head: Node3D
var _cam: Camera3D
var _env: Environment
var _static: StaticBody3D
var _chandelier: Node3D
var _chandelier_light: OmniLight3D
var _stair_light: OmniLight3D
var _pit_light: OmniLight3D
var _candles: Array[Dictionary] = []
var _candle_groups: Array[Dictionary] = []  # {light, kind, candles}
var _prop_spots: Array[Vector2] = []  # crates/barrels, kept free of candles and tentacles
var _candle_spots: Array[Vector2] = []  # room candle group centres
var _eyes: Array[Dictionary] = []
var _tentacles: Array[Dictionary] = []

var _wood_mats: Array[ShaderMaterial] = []
var _wood_floor: ShaderMaterial
var _wood_wall: ShaderMaterial
var _wood_ceiling: ShaderMaterial
var _wood_dark: ShaderMaterial
var _wood_door: ShaderMaterial
var _wood_crate: ShaderMaterial
var _unit_box: BoxMesh
var _plank_mesh: Mesh
var _black: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _tent_mat: ShaderMaterial
var _tentacle_mesh: Mesh  # the model's mesh plus a baked UV2 (along, around) for the skin shader
var _tentacle_len := 2.0  # model size, measured in _build_tentacles()
var _tentacle_radius := 0.12
var _sphere: SphereMesh

var _panel: PanelContainer
var _text: Label
var _hint: Label
var _button: Button
var _prompt: Label
## Frames left of the shader/glyph warm-up at the start (see _warm_up).
var _warmup_frames := 3
var _warmup_labels: Array[Label] = []
var _line := 0
var _lines := PackedStringArray()  # the bubbles being shown now
var _before_item := true  # true while showing the bubbles before the hand-over
var _sequence := {}  # from ShoggothMonologue.sequence()
var _type_tween: Tween
## The monster's recorded voice per bubble text (sandbox/jakub/voice/monster_export.py).  # jakub
const VOICES_PATH := "res://content/sfx/characters/monster/voices.json"
var _voices := {}  # bubble text -> sound name under content/sfx/  # jakub
var _voice: AudioStreamPlayer  # the bubble being spoken now  # jakub
var _voice_stream: AudioStream  # jakub
var _red: ColorRect  # the [slash] flash, over everything  # jakub
var _slashing := false  # a [slash] is playing: clicks don't advance the dialog


func _ready() -> void:
	if not Story.active and not (playtest and OS.has_feature("editor")):
		Story.reset()  # the game starts here: meeting 1 of the story
		Story.active = true
	if Story.active:  # reached through the game: the story decides what happens
		meeting = Story.meeting
		past_actions = Story.actions
	else:
		Settings.set_fullscreen(true)  # standalone playtest only; in the game Settings decides
	AudioManager.play_music("creepy_music_jakub_remix", 1.0, -6.0)  # jakub: the remix, a bit quieter
	_rng.seed = 2026  # same layout every run
	_hw = room_width / 2.0
	_hd = room_depth / 2.0
	_top_y = (step_count + 1) * step_rise
	_stairs_z0 = -_hd - step_count * step_run
	_door_z = _stairs_z0 - landing_depth
	_ensure_actions()
	if soundscape_scene:
		_sound = soundscape_scene.instantiate()
		add_child(_sound)
		_sound.set_mood_weight("asleep", 1.0)
	if rumble_sound:
		_rumble_player = AudioStreamPlayer.new()
		_rumble_player.stream = rumble_sound.duplicate()  # loop on a copy, the file stays as imported
		if "loop" in _rumble_player.stream:
			_rumble_player.stream.set("loop", true)
		_rumble_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
		_rumble_player.volume_db = -80.0
		add_child(_rumble_player)
		_rumble_player.play()
	_build_environment()
	_build_room()
	_build_floor()
	_build_stairs()
	_build_props()
	_build_chandelier()
	_build_pit()
	_build_candles()
	_build_tentacles()
	_build_player()
	_build_ui()
	_build_post()
	_build_handwriting()
	_apply_wood_style()
	if monologue:
		for problem in monologue.validate():
			push_warning("Shoggoth monologue: " + problem)
	for tag in past_actions:  # actions from earlier meetings are already in place
		start_effect(tag, true)
	_update_effects(0.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_prompt("WASD to move, mouse to look", 5.0)


func _process(delta: float) -> void:
	# Windows sends one huge mouse jump when the cursor gets captured (click in, pause menu closed,
	# alt-tab back): skip the motion of the next frames so the view doesn't snap round.  # filip
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if captured and not _was_captured:
		_look_skip = 3
	elif _look_skip > 0:
		_look_skip -= 1
	_was_captured = captured
	_time += delta
	_update_effects(delta)
	_update_candles()
	_update_lights()
	_update_post()
	_update_handwriting(delta)
	_update_tentacles(delta)
	_update_eyes()
	if _warmup_frames > 0:
		_warm_up()
	_shake = move_toward(_shake, 0.0, delta * 0.5)
	if _rumble_player:
		_update_rumble_sound(delta)
	# Camera shake: one-off jolts (_shake) plus the effects' continuous rumble,
	# which also has a slow heave so it feels like the room, not the camera.
	var rumble: float = _fx.rumble
	var heave := Vector2(sin(_time * 5.3), sin(_time * 4.1 + 1.0)) * rumble * 0.015
	_cam.h_offset = randf_range(-1.0, 1.0) * (_shake * 0.05 + rumble * 0.025) + heave.x
	_cam.v_offset = randf_range(-1.0, 1.0) * (_shake * 0.05 + rumble * 0.025) + heave.y
	var sway := 1.0 + _shake * 6.0 + rumble * 10.0
	_chandelier.rotation = Vector3(sin(_time * 0.7) * 0.02, 0.0, sin(_time * 0.53) * 0.025) * sway

	if _prompt_time > 0.0:
		_prompt_time -= delta
		if _prompt_time <= 0.0:
			_prompt.text = ""

	match _state:
		State.EXPLORE:
			var p := _player.global_position
			var debug_active := _debug_shown or _debug_busy  # F3 debug owns the shoggoth
			if not debug_active and p.y < 0.5 and Vector2(p.x, p.z).length() < trigger_radius:
				_reveal()
		State.CALM:
			if _at_door():
				_show_prompt("[E] Leave the cellar", 0.1)
		State.RUN:
			_show_prompt("RUN", 0.1)
			if _at_door():
				_state = State.ENDED
				neutral_ending.emit()
				_end_game(neutral_ending_scene, ShoggothMonologue.Ending.NEUTRAL)


func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	if _state == State.EXPLORE or _state == State.CALM or _state == State.RUN:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		dir = _player.transform.basis * Vector3(input.x, 0.0, input.y)
	_player.velocity.x = dir.x * walk_speed
	_player.velocity.z = dir.z * walk_speed
	if not _player.is_on_floor():
		_player.velocity.y -= 9.8 * delta
	_player.move_and_slide()
	_footsteps(delta)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var is_click := click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("toggle_debug"):
		debug_keys = not debug_keys
		_show_prompt("Debug keys %s   [F6]" % ("ON: F3 H J T Y P 1-9" if debug_keys else "OFF"), 2.5)
		return
	if debug_keys and _debug_input(event):
		return
	if _state == State.DIALOG:
		if is_click or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			_advance_dialog()
		return
	if _state == State.CHOICE:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif is_click and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _state != State.REVEAL:
		var motion := event as InputEventMouseMotion
		if _look_skip > 0 or motion.relative.length() > 600.0:  # filip: a capture jump, not a real turn
			return
		_player.rotate_y(-motion.relative.x * mouse_sensitivity)
		_head.rotation.x = clampf(_head.rotation.x - motion.relative.y * mouse_sensitivity, -1.4, 1.4)
	elif event.is_action_pressed("interact") and _state == State.CALM and _at_door():
		_leave()


## The debug keys (only while `debug_keys` is on; F6 toggles it). Returns true when the event was used.
func _debug_input(event: InputEvent) -> bool:
	if event.is_action_pressed("cycle_wood"):
		wood_style = ((wood_style + 1) % WoodStyle.size()) as WoodStyle
		return true
	if event.is_action_pressed("toggle_handwriting"):
		_handwriting_shown = not _handwriting_shown
		return true
	if event.is_action_pressed("cycle_handwriting") and not handwriting_styles.is_empty():
		handwriting_style = (handwriting_style + 1) % handwriting_styles.size()
		var path := handwriting_styles[handwriting_style].resource_path.get_file()
		_show_prompt("Handwriting %d/%d: %s   [J] next" % [handwriting_style + 1, handwriting_styles.size(), path], 2.5)
		return true
	if event.is_action_pressed("toggle_post"):
		_post_bypass = not _post_bypass
		_show_prompt("Post-processing %s   [P]" % ("OFF" if _post_bypass else "ON"), 2.0)
		return true
	for n in range(1, 10):  # 1-9: start/end the monologue's effects in list order, for tuning
		if event.is_action_pressed("test_effect_%d" % n) and monologue and n <= monologue.effects.size():
			var e := monologue.effects[n - 1]
			# Emotions toggle; actions add one more copy per press.
			var on := effect_stacks(e.tag) > 0
			if on and not e.permanent:
				end_effect(e.tag)
			else:
				start_effect(e.tag)
			var state := "off" if on and not e.permanent else "on ×%d" % effect_stacks(e.tag)
			_show_prompt("Effect %d [%s]: %s" % [n, e.tag, state], 2.0)
			return true
	if event.is_action_pressed("debug_shoggoth"):
		_toggle_debug_shoggoth()
		return true
	if event.is_action_pressed("cycle_tentacle_skin"):
		tentacle_style = ((tentacle_style + 1) % TentacleStyle.size()) as TentacleStyle
		return true
	return false


# --- story beats -------------------------------------------------------------

func _reveal() -> void:
	_state = State.REVEAL  # from here until the monologue ends, mouse look is ignored
	_prompt.text = ""
	_gaze_into_pit()
	await _awaken()
	revealed.emit()
	await _wait(0.8)
	_start_dialog()


## Turns the player (yaw) and head (pitch) smoothly to look into the pit.
func _gaze_into_pit() -> void:
	var eye := _head.global_position
	var d := Vector3(0.0, -gaze_depth, 0.0) - eye
	var yaw := atan2(-d.x, -d.z)  # the player looks along -Z
	var pitch := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)
	var from_yaw := _player.rotation.y
	var to_yaw := from_yaw + wrapf(yaw - from_yaw, -PI, PI)  # shortest way round
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_player, "rotation:y", to_yaw, gaze_turn_time)
	tw.tween_property(_head, "rotation:x", pitch, gaze_turn_time)


## Candles blown out, eyes open, tentacles emerge.
func _awaken() -> void:
	if _sound:
		_sound.fade_mood("asleep", 0.0, sound_wake_time)
	# Don't sprout a tentacle right inside the player.
	var p := _player.global_position
	for tent in _tentacles:
		var b: Vector3 = tent.base
		tent.delay = 99.0 if Vector2(b.x - p.x, b.z - p.z).length() < 1.3 else tent.delay0
	await _blow_out()
	await _wait(1.0)
	var tw := create_tween()
	tw.tween_property(self, "_eye_amt", 1.0, 2.5)
	await _wait(1.5)
	_shake = 0.6
	tw = create_tween()
	tw.tween_property(self, "_tent_amt", 1.0, 3.5)
	await tw.finished


## Eyes close, tentacles pulled back one by one, candles relight.
func _calm_down() -> void:
	if _sound:
		_sound.fade_mood("asleep", 1.0, sound_sleep_time)
	_shake = 1.2
	create_tween().tween_property(self, "_eye_amt", 0.0, 1.2)
	_retreat_tentacles()  # not awaited: runs alongside the relight below
	await _wait(2.0)
	await _relight()
	while _tent_amt > 0.0:  # set to 0 when the last tentacle is gone
		await get_tree().process_frame


## DEBUG (F3): wake / calm the shoggoth without the dialog. Only while
## exploring; walking up to the pit afterwards still runs the normal sequence.
func _toggle_debug_shoggoth() -> void:
	if _state != State.EXPLORE or _debug_busy:
		return
	_debug_busy = true
	if _debug_shown:
		_show_prompt("DEBUG: shoggoth hiding", 2.0)
		await _calm_down()
	else:
		_show_prompt("DEBUG: shoggoth waking (no dialog)", 2.0)
		await _awaken()
	_debug_shown = not _debug_shown
	_debug_busy = false


## Plays the selected meeting: `before` bubbles, then the hand-over button (if
## the meeting has an item), then the branch + `after` (or the ending).
func _start_dialog() -> void:
	var brought: Array[bool] = [true, brought_real_book, brought_real_skeleton, brought_real_dog, brought_real_girl]
	if Story.active:
		brought = Story.brought_real
	_sequence = monologue.sequence(meeting - 1, brought)
	var info: String = _sequence.title
	if _sequence.item != "":
		info += "  ·  brought: %s" % _sequence.item
	if _sequence.ending != ShoggothMonologue.Ending.NONE:
		var ending_name: String = ShoggothMonologue.Ending.keys()[_sequence.ending]
		info += "  ·  fakes %d → %s ending" % [monologue.count_fakes(brought), ending_name.capitalize()]
	if debug_keys:  # meeting / item / ending info is for testing only (F6 turns the debug keys on)
		_show_prompt(info, 5.0)
	_state = State.DIALOG
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_play_lines(_sequence.before, true)


## Shows `bubbles` one by one; `before_item` says what comes after the last one.
func _play_lines(bubbles: PackedStringArray, before_item: bool) -> void:
	_lines = bubbles
	_before_item = before_item
	_line = 0
	if _lines.is_empty():
		_lines_done()
		return
	_state = State.DIALOG
	_hint.show()
	_panel.show()
	_show_line()


## Shows the current bubble. Its [tag] / [/tag] start and end effects as it
## appears; a bubble with only tags shows no box and moves straight on.
func _show_line() -> void:
	var parsed := ShoggothMonologue.parse_bubble(_lines[_line])
	for tag: String in parsed.ends:
		end_effect(tag)
	for tag: String in parsed.starts:
		if tag not in ShoggothMonologue.SCREEN_TAGS:
			start_effect(tag)
	if "slash" in parsed.starts:
		await _slash()
	var text: String = parsed.text
	if text == "":
		_line += 1
		if _line < _lines.size():
			_show_line()
		else:
			_lines_done()
		return
	_panel.show()
	_text.text = text
	_text.visible_ratio = 0.0
	if _type_tween:
		_type_tween.kill()
	_type_tween = create_tween()
	_type_tween.tween_property(_text, "visible_ratio", 1.0, 0.04 * text.length())
	_speak(text)  # jakub


## Plays the monster's recording of this bubble, cutting off the previous one.  # jakub
func _speak(text: String) -> void:
	if _voices.is_empty() and FileAccess.file_exists(VOICES_PATH):
		_voices = JSON.parse_string(FileAccess.get_file_as_string(VOICES_PATH))
	if is_instance_valid(_voice) and _voice.playing and _voice.stream == _voice_stream:  # pooled player: still ours?
		_voice.stop()
	var key := " ".join(text.replace("\n", " ").split(" ", false))
	_voice = AudioManager.play_sfx(_voices[key], 0.0, 0.0) if _voices.has(key) else null
	_voice_stream = _voice.stream if _voice else null


func _advance_dialog() -> void:
	if _slashing:
		return
	if _type_tween and _type_tween.is_running():
		_type_tween.kill()
		_text.visible_ratio = 1.0
		return
	_line += 1
	if _line < _lines.size():
		_show_line()
	else:
		_lines_done()


func _lines_done() -> void:
	if _before_item and _sequence.item != "":
		_state = State.CHOICE  # hand the item over
		_hint.hide()
		_panel.hide()
		_button.text = "Sacrifice the %s" % _sequence.item
		_button.show()
	elif _before_item:
		_play_lines(_sequence.after, false)  # no item: straight on
	else:
		_finish_meeting()


func _on_sacrifice() -> void:
	_button.hide()
	sacrificed.emit(_sequence.item)
	_shake = 0.5
	_play_lines(_sequence.after, false)


## [slash]: the shoggoth strikes the player. The box hides, the screen flashes red with a cut
## sound and a jolt, then the dialog goes on with the next bubble.  # jakub
func _slash() -> void:
	_slashing = true
	_panel.hide()
	AudioManager.play_sfx("stings/slash", 0.0, 0.0)
	AudioManager.play_sfx("stings/scare_01", -6.0, 0.0)
	_shake = 1.5
	_red.color.a = 0.0
	_red.show()
	var tween := create_tween()
	tween.tween_property(_red, "color:a", 0.85, 0.05)
	tween.tween_interval(0.35)
	tween.tween_property(_red, "color:a", 0.0, 1.0)
	await tween.finished
	_red.hide()
	await _wait(0.3)
	_slashing = false


func _finish_meeting() -> void:
	match _sequence.ending:
		ShoggothMonologue.Ending.BAD:
			_bad_ending()
			return
		ShoggothMonologue.Ending.NEUTRAL:
			_neutral_ending()
			return
	_state = State.CALMING
	_panel.hide()
	_end_all_emotions()  # anything without a [/tag] fades out now; actions stay
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _calm_down()
	if _sequence.ending == ShoggothMonologue.Ending.GOOD:
		_state = State.ENDED
		good_ending.emit()
		_end_game(good_ending_scene, ShoggothMonologue.Ending.GOOD)
		return
	_state = State.CALM
	_show_prompt("Climb back up the stairs.", 4.0)


## The shoggoth stays as it is (emotions keep going) and the player can only watch.
func _bad_ending() -> void:
	_state = State.ENDED
	_panel.hide()
	_hint.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _wait(bad_ending_hold)
	bad_ending.emit()
	_end_game(bad_ending_scene, ShoggothMonologue.Ending.BAD)


## The shoggoth stays, the room shakes and the player has to reach the door.
func _neutral_ending() -> void:
	_state = State.RUN
	_panel.hide()
	_hint.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_shake = 1.0
	create_tween().tween_property(self, "_ending_rumble", run_rumble, 1.0)


## Ends the game: the cutscene of `ending` (Story.ENDING_CUTSCENES, which leads on
## to `scene`) if it has one, otherwise straight to `scene`, its game over screen.
func _end_game(scene: String, ending: ShoggothMonologue.Ending) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Story.reset()
	if scene == "":
		scene = Story.AFTER_ENDING
	SceneManager.change_scene(Story.ENDING_CUTSCENES.get(ending, scene))  # filip: the cutscene of the ending that ran


func _leave() -> void:
	_state = State.LEAVING
	_prompt.text = ""
	exited.emit()
	AudioManager.play_sfx("objects/door_open")  # out of the house
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if exit_scene != "":
		SceneManager.change_scene(exit_scene)
		return
	# Follow the story: the act this meeting demanded the item for, or the menu after the ending.
	Story.meeting = meeting
	var next := Story.next_scene()
	if next == Story.AFTER_ENDING:
		Story.reset()
		next = Story.ENDING_CUTSCENES.get(int(_sequence.get("ending", 0)), next)  # filip: ending cutscene, then the menu
	SceneManager.change_scene(next)


## A gust from the pit: candles nearest the pit (the chandelier first) gutter
## and go out first, the wave rolls outward. Each candle flickers hard but
## keeps a small glow until it finally dies.
func _blow_out() -> void:
	var max_d := _max_candle_distance()
	for c in _candles:
		c.state = CandleState.BLOWING
		c.t0 = _time + _candle_distance(c) / max_d * blowout_spread + _rng.randf_range(0.0, 0.25)
		c.dur = blowout_time * _rng.randf_range(0.7, 1.3)
	await _wait(blowout_spread + blowout_time * 1.3 + 0.4)


## Candles catch again, rolling outward from the pit.
func _relight() -> void:
	var max_d := _max_candle_distance()
	for c in _candles:
		c.state = CandleState.LIGHTING
		c.t0 = _time + _candle_distance(c) / max_d * blowout_spread * 0.6 + _rng.randf_range(0.0, 0.3)
		c.dur = _rng.randf_range(0.4, 0.7)
	await _wait(blowout_spread * 0.6 + 1.1)


func _candle_distance(c: Dictionary) -> float:
	var p := (c.root as Node3D).global_position
	return Vector2(p.x, p.z).length()


func _max_candle_distance() -> float:
	var d := 0.01
	for c in _candles:
		d = maxf(d, _candle_distance(c))
	return d


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds).timeout


func _at_door() -> bool:
	var p := _player.global_position
	return p.z < _door_z + 1.0 and p.y > _top_y - 0.3


func _show_prompt(text: String, seconds: float) -> void:
	_prompt.text = text
	_prompt_time = seconds


# --- per-frame animation -----------------------------------------------------

# --- emotions and actions ------------------------------------------------------

## Starts an effect by tag (from a bubble's [tag], a number key, or past_actions).
## Every start adds one more copy that stacks with the others, each with its own
## fade-in, so [grow][grow][grow] applies it three times. `instant` skips the
## fade-in (actions from earlier meetings).
func start_effect(tag: String, instant := false) -> void:
	var e := monologue.find_effect(tag) if monologue else null
	if e == null:
		push_warning("Shoggoth: unknown effect [%s]" % tag)
		return
	_effects.append({"effect": e, "w": 1.0 if instant else 0.0, "target": 1.0})
	if e.permanent and not instant:
		action_taken.emit(tag)  # once per copy, so the game remembers how many
		if Story.active:
			Story.actions.append(tag)  # shown again from the start of later meetings


## Ends every copy of an emotion ([/tag]); actions can't be ended.
func end_effect(tag: String) -> void:
	for entry in _effects:
		var e: ShoggothEffect = entry.effect
		if e.tag == tag and not e.permanent:
			entry.target = 0.0


## How many copies of this effect are running (not fading out).
func effect_stacks(tag: String) -> int:
	var n := 0
	for entry in _effects:
		if (entry.effect as ShoggothEffect).tag == tag and entry.target > 0.0:
			n += 1
	return n


func _end_all_emotions() -> void:
	for entry in _effects:
		if not (entry.effect as ShoggothEffect).permanent:
			entry.target = 0.0


## Fades every effect copy toward its target and combines them into _fx:
## percentages (counts, thickness, speed) add up, eye size multiplies,
## shake/rumble take the strongest, the eye colour blends in each
## colour-changing effect by its strength.
func _update_effects(delta: float) -> void:
	var fx := {
		"eye_shake": 0.0, "eye_size": 1.0, "eye_count": 0.0, "eye_color": eye_color,
		"tentacle_count": 0.0, "thickness": 1.0, "speed": 1.0, "rumble": 0.0,
	}
	for entry in _effects:
		var e: ShoggothEffect = entry.effect
		var fading_in: bool = entry.target > entry.w
		var time := e.fade_in if fading_in else e.fade_out
		entry.w = move_toward(entry.w, entry.target, delta / maxf(time, 0.01))
		var w := smoothstep(0.0, 1.0, entry.w)
		fx.eye_shake = maxf(fx.eye_shake, e.eye_shake * w)
		fx.eye_size *= lerpf(1.0, e.eye_size, w)
		fx.eye_count += e.eye_count * w
		if e.change_eye_color:
			fx.eye_color = (fx.eye_color as Color).lerp(e.eye_color, w)
		fx.tentacle_count += e.tentacle_count * w
		fx.thickness += e.tentacle_thickness * w
		fx.speed += e.tentacle_speed * w
		fx.rumble = maxf(fx.rumble, e.rumble * w)
	fx.rumble = maxf(fx.rumble, _ending_rumble)
	_effects = _effects.filter(func(entry: Dictionary) -> bool: return entry.w > 0.0 or entry.target > 0.0)
	if _sound:
		_update_sound_moods()
	fx.thickness = maxf(fx.thickness, 0.1)
	fx.speed = maxf(fx.speed, 0.05)
	_fx = fx
	_eye_mat.albedo_color = fx.eye_color
	_eye_mat.emission = fx.eye_color
	_eye_mat.emission_energy_multiplier = _eye_energy(fx.eye_color)


## The rumble loop follows how hard the room shakes (jolts and effect rumble).
func _update_rumble_sound(delta: float) -> void:
	var want := clampf(maxf(_shake, _fx.rumble), 0.0, 1.0)
	_rumble_level = move_toward(_rumble_level, want, delta * 4.0)  # quick swell, no clicks
	_rumble_player.volume_db = linear_to_db(_rumble_level) + rumble_volume_db if _rumble_level > 0.001 else -80.0


## Sound moods follow the effects with the same tag, at the same strength
## (copies of one tag add up, capped at 1). "asleep" is left to wake/calm.
func _update_sound_moods() -> void:
	var weights := {}
	for entry in _effects:
		var tag: String = (entry.effect as ShoggothEffect).tag
		weights[tag] = minf(weights.get(tag, 0.0) + smoothstep(0.0, 1.0, entry.w), 1.0)
	for m: ShoggothSoundMood in _sound.moods:
		if m.tag != "asleep":
			_sound.set_mood_weight(m.tag, weights.get(m.tag, 0.0))


## Per candle: brightness `level` from its state (calm flicker, wind, relight),
## applied to its flame, its wax glow and its group's light.
func _update_candles() -> void:
	# Each group (one draught, one light) gets its own uneven 0..1 flicker.
	var group_flicker := PackedFloat32Array()
	for g in _candle_groups:
		var t: float = _time * (g.speed as float) + (g.phase as float)
		var n := sin(t * 2.3) * 0.45 + sin(t * 5.7 + 1.3) * 0.3 + sin(t * 13.1 + 2.1) * 0.25
		group_flicker.append(clampf(0.5 + 0.5 * n, 0.0, 1.0))

	var total := 0.0
	for c in _candles:
		var ph: float = c.phase
		var u: float = (_time - c.t0) / c.dur
		var fast := 0.5 + 0.5 * sin(_time * 37.0 + ph) * sin(_time * 23.7 + ph * 1.3)
		var own := 0.5 + 0.5 * sin(_time * 7.3 + ph) * sin(_time * 3.1 + ph * 2.0)  # this flame alone
		var calm := 1.0 - calm_flicker * (0.7 * group_flicker[c.group] + 0.3 * own)
		var level := calm
		var bend := 0.0
		match c.state:
			CandleState.BLOWING:
				if u >= 1.0:
					c.state = CandleState.OUT
					level = 0.0
				elif u >= 0.0:
					# Fighting the wind: violent flicker that never quite reaches zero, fading overall.
					level = maxf(0.12, (0.2 + 0.8 * fast) * (1.0 - 0.75 * u))
					bend = (1.0 - level) * 0.6 * (c.lean as float)
			CandleState.OUT:
				level = 0.0
			CandleState.LIGHTING:
				if u >= 1.0:
					c.state = CandleState.LIT
				elif u >= 0.0:
					level = smoothstep(0.0, 1.0, u) * (0.7 + 0.3 * fast)
				else:
					level = 0.0
		c.level = level
		total += level
		var flame: MeshInstance3D = c.flame
		if flame:
			flame.visible = level > 0.01
			flame.scale = Vector3(0.75 + 0.25 * level, 0.3 + 0.7 * level, 1.0)
			var fm: ShaderMaterial = c.flame_mat
			fm.set_shader_parameter("level", level)
			fm.set_shader_parameter("lean", bend)
			fm.set_shader_parameter("flame_color", flame_color)
			fm.set_shader_parameter("energy", flame_energy)
		if c.wax_mat:
			var wax: StandardMaterial3D = c.wax_mat
			wax.emission = flame_color
			wax.emission_energy_multiplier = 1.5 * level
	_light = total / _candles.size() if not _candles.is_empty() else 1.0

	for g in _candle_groups:
		var sum := 0.0
		for i: int in g.candles:
			sum += _candles[i].level
		var avg := sum / maxf(1.0, (g.candles as Array).size())
		var base := candle_light_energy
		if g.kind == LightKind.CHANDELIER:
			base = light_energy
		elif g.kind == LightKind.LANDING:
			base = 0.7
		var light: OmniLight3D = g.light
		light.light_energy = base * avg
		if g.kind == LightKind.ROOM:
			light.omni_range = candle_light_range
			light.light_color = flame_color.lerp(Color.WHITE, 0.35)


func _update_lights() -> void:
	_env.ambient_light_energy = lerpf(ambient_dark, ambient_lit, _light)
	_pit_light.light_energy = 0.9 * maxf(_eye_amt, _tent_amt) * (1.0 - 0.7 * _light)


## Poses every tentacle's bone chain. Each bone gets a share of: the curl
## (weighted toward the tip), two travelling waves, and a slowly rotating bend
## direction that turns the curl into a 3D spiral. The first bone also leans
## and reaches toward the player. Growing = sliding out of its hole along its
## own axis + uncurling; retreating is the reverse, each on its own schedule,
## thrashing harder while it is being pulled.
func _update_tentacles(delta: float) -> void:
	if _tentacles.is_empty():
		return
	_apply_tentacle_skin()
	var cam_pos := _cam.global_position
	var curl_rad := deg_to_rad(curl)
	var wave_rad := deg_to_rad(wave)
	# Effects change how many are out: the first N in _tentacle_order are wanted;
	# each one slides in/out of its hole on its own (the same path-following
	# motion as the whole shoggoth), even while hidden, so it's ready at the reveal.
	var wanted := clampi(roundi(_base_tentacles * (1.0 + _fx.tentacle_count)), 0, _tentacle_order.size())
	for k in _tentacle_order.size():
		var t: Dictionary = _tentacles[_tentacle_order[k]]
		var target := 1.0 if k < wanted else 0.0
		t.presence = move_toward(t.presence, target, delta / (tentacle_appear_time * (t.appear_k as float)))
	for tent in _tentacles:
		var emerge := smoothstep(0.0, 1.0, clampf((_tent_amt - tent.delay) / 0.5, 0.0, 1.0))
		var pulled := _retract_amount(tent)
		var g := emerge * (1.0 - pulled) * smoothstep(0.0, 1.0, tent.presence)
		tent.grow = g
		var root: Node3D = tent.root
		root.visible = g > 0.001
		if not root.visible:
			continue
		var skel: Skeleton3D = tent.skel
		var bones: Array[int] = tent.bones
		var rests: PackedFloat32Array = tent.rests
		var r: Vector3 = tent.rand  # per-tentacle random numbers in -1..1
		var ph: float = tent.phase
		var thick: float = tent.thick * tentacle_thickness * _fx.thickness
		var length: float = tent.length
		# While being pulled: thrash harder, and/or freeze the shape so the tip
		# traces a cleaner path (retreat_freeze).
		var pulling := 0.0  # ramps to 1 over the first 0.2 s of this tentacle's pull
		if tent.retreat_t0 >= 0.0 and pulled < 1.0:
			pulling = clampf((_time - (tent.retreat_t0 as float)) / 0.2, 0.0, 1.0)
		var thrash := 1.0 + retreat_thrash * (1.0 - retreat_freeze) * 4.0 * pulled * (1.0 - pulled)
		var speed: float = (1.0 + r.x * variance * 0.6) * (1.0 + (thrash - 1.0) * 1.5) * (1.0 - retreat_freeze * pulling) * _fx.speed
		var curl_k := 1.0 + r.y * variance * 0.5
		var wave_k := (1.0 + r.z * variance * 0.6) * thrash
		tent.clock += delta * speed  # own clock, so speeding up never jumps the motion
		var t_now: float = tent.clock

		# Lean (fixed per tentacle) blended toward the player.
		var base: Vector3 = tent.base
		var up: Vector3 = (Vector3.UP.slerp(tent.lean_dir, deg_to_rad(lean * tent.lean_k) / (PI / 2))).normalized()
		var to_cam := (cam_pos - base).normalized()
		up = up.slerp(to_cam, reach * emerge * 0.6).normalized()
		var lean_q := Quaternion(Vector3.UP, up) if not up.is_equal_approx(Vector3.UP) else Quaternion.IDENTITY

		# In/out of the hole along its own path, like a rope through a hole:
		# the hidden part (1 - g of the length) is below the hole, straight along
		# the base direction; every bone takes the bend of the path point it now
		# sits on, so the bend pattern shifts toward the tip and the tip retraces
		# the body's curve. Bones keep their length (nothing shrinks).
		var hidden := 1.0 - g  # as a fraction of the length
		root.transform = Transform3D(Basis.from_scale(Vector3.ONE * thick), base - up * (hidden * length))
		var stretch := length / (_tentacle_len * thick)
		var arc: PackedFloat32Array = tent.arc  # each bone's position along the length, 0..1

		var breathe := 1.0 + curl_breathing * sin(t_now * 0.5 + ph * 2.0)
		var n := bones.size()
		for i in n:
			var q := Quaternion.IDENTITY
			var t := arc[i] - hidden  # this bone's place on the path; < 0 = still below the hole
			if t >= 0.0:
				var a := ph + t_now * twist_speed + t * curl_spiral * PI
				var axis1 := Vector3(cos(a), 0.0, sin(a))
				var axis2 := Vector3(-sin(a), 0.0, cos(a))
				# Bend per unit of length (each integrates to 1 over the tentacle)
				# times this bone's length, so the curve keeps its shape when it
				# slides onto shorter or longer bones.
				# The joint turns the curve for the stretch centred on it (half of
				# the bone before, half of the bone after).
				var seg := ((arc[i + 1] if i + 1 < n else 1.0) - arc[maxi(i - 1, 0)]) * 0.5
				var curl_w := pow(t, curl_focus) * (curl_focus + 1.0) * seg
				var wave_w := (0.4 + t) / 0.9 * seg
				var bend := curl_rad * curl_k * breathe * curl_w
				bend += wave_rad * wave_k * wave_w * sin(t_now * wave_speed * TAU * 0.35 - t * waves_along * TAU + ph)
				var bend2 := wave_rad * 0.6 * wave_k * wave_w * sin(t_now * wave_speed * TAU * 0.25 - t * waves_along * TAU * 0.8 + ph * 1.9)
				q = Quaternion(axis1, bend) * Quaternion(axis2, bend2)
			if i == 0:
				q = lean_q * q
			else:
				skel.set_bone_pose_position(bones[i], Vector3(0.0, rests[i] * stretch, 0.0))
			skel.set_bone_pose_rotation(bones[i], q)

		var eb: int = bones[int(n * 0.72)]
		var eye_t := 0.72
		var radius := _tentacle_radius * thick * (1.0 - 0.8 * eye_t)
		var p := skel.global_transform * skel.get_bone_global_pose(eb).origin
		tent.eye_pos = p + (cam_pos - p).normalized() * radius * 0.8
		tent.eye_size = radius * 1.2


## 0..1 how far this tentacle has been pulled back into the void.
## Most get a slow start and a final yank; some tug, slip back out a little,
## then get yanked.
func _retract_amount(tent: Dictionary) -> float:
	if tent.retreat_t0 < 0.0:
		return 0.0
	var p := clampf((_time - tent.retreat_t0) / tent.retreat_dur, 0.0, 1.0)
	if tent.stutter:
		var tug := 0.35 * smoothstep(0.0, 0.3, p)
		var slip := 0.12 * sin(clampf((p - 0.3) / 0.2, 0.0, 1.0) * PI)
		return tug - slip + 0.65 * pow(clampf((p - 0.5) / 0.5, 0.0, 1.0), 2.0)
	return pow(p, 2.2)


## Starts every tentacle's retreat at its own moment; returns when the last one is gone.
func _retreat_tentacles() -> void:
	var end := _time
	for tent in _tentacles:
		tent.retreat_t0 = _time + _rng.randf_range(0.0, retreat_spread)
		tent.retreat_dur = retreat_time * _rng.randf_range(0.6, 1.5)
		tent.stutter = _rng.randf() < retreat_stutter
		end = maxf(end, tent.retreat_t0 + tent.retreat_dur)
	await _wait(end - _time + 0.1)
	_tent_amt = 0.0
	for tent in _tentacles:
		tent.retreat_t0 = -1.0


func _apply_tentacle_skin() -> void:
	_tent_mat.set_shader_parameter("base_color", skin_base_color)
	_tent_mat.set_shader_parameter("tip_color", skin_tip_color)
	_tent_mat.set_shader_parameter("roughness_value", skin_roughness)
	_tent_mat.set_shader_parameter("specular_value", skin_specular)
	_tent_mat.set_shader_parameter("metallic_value", skin_metallic)
	_tent_mat.set_shader_parameter("wetness", skin_wetness)
	_tent_mat.set_shader_parameter("rim_value", skin_rim)
	_tent_mat.set_shader_parameter("rim_tint_value", skin_rim_tint)
	_tent_mat.set_shader_parameter("backlight_color", skin_backlight)
	_tent_mat.set_shader_parameter("pattern_color", skin_pattern_color)
	_tent_mat.set_shader_parameter("pattern_strength", skin_pattern_strength)
	_tent_mat.set_shader_parameter("pattern_scale", skin_pattern_scale)
	_tent_mat.set_shader_parameter("pattern_veins", skin_pattern_veins)
	_tent_mat.set_shader_parameter("bump_strength", skin_bump)
	_tent_mat.set_shader_parameter("glow_color", skin_glow_color)
	_tent_mat.set_shader_parameter("glow_strength", skin_glow)


## Shaders compile and font glyphs render the first time they are drawn, which
## froze the game when the shoggoth first appeared (worst on web). For the first
## few frames (behind the SceneManager fade) this draws one tiny tentacle and eye
## right in front of the camera, the handwriting and the UI text, so that work
## happens at load. Runs after the normal updates, which hide everything again
## on the next frame (they also reset the moved tentacle and eye).
func _warm_up() -> void:
	_warmup_frames -= 1
	if _warmup_frames <= 0:
		for l in _warmup_labels:
			l.queue_free()
		_warmup_labels.clear()
		return
	var front := _cam.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.02), Vector3(0.0, 0.0, -1.0))
	if not _tentacles.is_empty():
		var root: Node3D = _tentacles[0].root
		root.global_transform = front
		root.visible = true
	if not _eyes.is_empty():
		var ball: Node3D = _eyes[0].ball
		(_eyes[0].pivot as Node3D).global_position = front.origin
		ball.scale = Vector3.ONE * 0.02
		ball.visible = true
	if not handwriting_styles.is_empty():
		_handwriting.texture = handwriting_styles[0]
		_handwriting.size = Vector2(4.0, 4.0)
		_handwriting.visible = true
	if _warmup_labels.is_empty():
		const GLYPHS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789 .,;:!?'\"-()[]/…—"
		for font_size in [14, 22, 26, 28]:  # the UI's font sizes (_build_ui)
			var l := Label.new()
			l.text = GLYPHS
			l.add_theme_font_size_override("font_size", font_size)
			l.modulate.a = 0.02  # still drawn (fully transparent items are skipped)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_prompt.add_sibling(l)
			_warmup_labels.append(l)


## Per-bone shares of the curl (pushed toward the tip by curl_focus) and of the waves.
func _update_eyes() -> void:
	var cam_pos := _cam.global_position
	var delta := get_process_delta_time()
	# Effects change how many pit eyes are open, like the tentacles.
	var wanted := clampi(roundi(_base_eyes * (1.0 + _fx.eye_count)), 0, _eye_order.size())
	for k in _eye_order.size():
		var pe: Dictionary = _eyes[_eye_order[k]]
		pe.presence = move_toward(pe.presence, 1.0 if k < wanted else 0.0, delta / 0.8)
	var shake: float = _fx.eye_shake
	for e in _eyes:
		var pivot: Node3D = e.pivot
		var ball: Node3D = e.ball
		var amt: float
		var size: float = e.size
		var t: int = e.tentacle
		var pos: Vector3 = e.pos
		if t < 0:
			amt = clampf((_eye_amt - e.delay) / 0.4, 0.0, 1.0) * (e.presence as float)
		else:
			var tent: Dictionary = _tentacles[t]
			amt = clampf((tent.grow - 0.6) / 0.4, 0.0, 1.0)
			size = tent.eye_size
			pos = tent.eye_pos
		size *= _fx.eye_size
		# Shaking: a fast jitter of up to about half the eye's size.
		var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * size * 0.5
		pivot.position = pos + jitter
		ball.visible = amt > 0.001
		if not ball.visible:
			continue
		ball.scale = Vector3.ONE * size * smoothstep(0.0, 1.0, amt)
		if pivot.global_position.distance_squared_to(cam_pos) > 0.01:
			pivot.look_at(cam_pos)


# --- building the cellar -----------------------------------------------------

func _ensure_actions() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"interact": [KEY_E],
		"cycle_wood": [KEY_T],
		"cycle_tentacle_skin": [KEY_Y],
		"toggle_debug": [KEY_F6],
		"debug_shoggoth": [KEY_F3],
		"toggle_post": [KEY_P],
		"toggle_handwriting": [KEY_H],
		"cycle_handwriting": [KEY_J],
		"test_effect_1": [KEY_1], "test_effect_2": [KEY_2], "test_effect_3": [KEY_3],
		"test_effect_4": [KEY_4], "test_effect_5": [KEY_5], "test_effect_6": [KEY_6],
		"test_effect_7": [KEY_7], "test_effect_8": [KEY_8], "test_effect_9": [KEY_9],
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


## A wood material; `tint` darkens/brightens one kind of surface, the style sets the rest.
func _wood(tint: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WOOD_SHADER
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("normal_flatten", normal_flatten)
	_wood_mats.append(mat)
	return mat


func _apply_wood_style() -> void:
	var style: Dictionary = WOOD_STYLES[wood_style]
	for mat in _wood_mats:
		for key: String in style:
			if key != "name":
				mat.set_shader_parameter(key, style[key])
	if _prompt:
		_show_prompt("Wood: %s   [T] next" % style.name, 2.5)


## Turns the plank model into a unit-sized mesh: centred, longest side along X,
## thinnest along Y, each side 1 m. Scaling an instance then gives exact sizes.
func _make_plank_mesh() -> Mesh:
	if plank_model == null:
		return _unit_box
	var root := plank_model.instantiate()
	var mi := _find_mesh_instance(root)
	if mi == null:
		push_warning("plank_model has no MeshInstance3D, using boxes")
		root.free()
		return _unit_box
	var to_root := Transform3D.IDENTITY  # the mesh's transform relative to the model root
	var n: Node = mi
	while n != root:
		to_root = (n as Node3D).transform * to_root
		n = n.get_parent()
	var box := to_root * mi.mesh.get_aabb()
	# Sort the axes: long -> X, thin -> Y, middle -> Z.
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool: return box.size[a] > box.size[b])
	var perm := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	perm[order[0]] = Vector3.RIGHT
	perm[order[2]] = Vector3.UP
	perm[order[1]] = Vector3.BACK
	if perm.determinant() < 0.0:
		perm[order[1]] = Vector3.FORWARD  # keep it a rotation, not a mirror
	var unit := Vector3(1.0 / box.size[order[0]], 1.0 / box.size[order[2]], 1.0 / box.size[order[1]])
	var norm := Transform3D(Basis.from_scale(unit) * perm, Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, -box.get_center()) * to_root
	var normal_basis := norm.basis.inverse().transposed()

	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			verts[i] = norm * verts[i]
		arrays[Mesh.ARRAY_VERTEX] = verts
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in normals.size():
				normals[i] = (normal_basis * normals[i]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null  # the wood shader doesn't use normal maps
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	root.free()
	return out


func _find_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		return node
	for child in node.get_children():
		var found := _find_mesh_instance(child)
		if found:
			return found
	return null


## Transform that stretches the unit plank to `length` x `thick` x `width`,
## with its length along `length_axis` and its thickness along `thick_axis`.
func _plank(center: Vector3, length_axis: Vector3, thick_axis: Vector3, length: float, thick: float, width: float) -> Transform3D:
	var x := length_axis.normalized() * length
	var y := thick_axis.normalized() * thick
	var z := length_axis.cross(thick_axis).normalized() * width
	return Transform3D(Basis(x, y, z), center)


func _add_planks(xforms: Array[Transform3D], mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _plank_mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # dents shadowing each other = stripes
	add_child(mmi)


## Vertical boards along the floor line a -> b, on the wall face whose normal is `inward`.
func _board_wall(a: Vector3, b: Vector3, y0: float, height: float, inward: Vector3, out: Array[Transform3D]) -> void:
	var length := a.distance_to(b)
	if length <= 0.01 or height <= 0.01:
		return
	var dir := (b - a) / length
	var n := maxi(1, roundi(length / plank_width))
	var w := length / n
	for i in n:
		var center := a + dir * ((i + 0.5) * w) + Vector3(0, y0 + height / 2, 0) + inward * (BOARD / 2)
		out.append(_plank(center, Vector3.UP, inward, height, BOARD, w - 0.012))


func _mesh(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D = null, rot := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(rot, pos)
	(parent if parent else self).add_child(mi)
	return mi


## A unit box scaled to `size` (scaled, not sized, so the wood grain follows the long side).
func _box(size: Vector3, pos: Vector3, mat: Material, collide := false, rot := Basis.IDENTITY) -> MeshInstance3D:
	if collide:
		_collider(size, Transform3D(rot, pos))
	return _mesh(_unit_box, pos, mat, null, rot * Basis.from_scale(size))


func _collider(size: Vector3, xform: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xform
	_static.add_child(cs)


## Evenly spaced positions across [-half, half], about `spacing` apart, ends excluded.
func _spread(half: float, spacing: float) -> Array[float]:
	var out: Array[float] = []
	var n := maxi(1, roundi(half * 2.0 / spacing))
	for i in n:
		out.append(-half + (i + 0.5) * half * 2.0 / n)
	return out


func _build_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color.BLACK
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.4, 0.33, 0.25)
	_env.ambient_light_energy = ambient_lit
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 1.0
	_env.glow_bloom = 0.05
	_env.fog_enabled = fog_density > 0.0
	_env.fog_light_color = Color(0.06, 0.05, 0.04)
	_env.fog_density = fog_density
	_env.fog_sky_affect = 0.0  # keep the pit pitch black
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	_static = StaticBody3D.new()
	add_child(_static)

	_wood_floor = _wood(1.0)
	_wood_wall = _wood(0.8)
	_wood_ceiling = _wood(0.6)
	_wood_dark = _wood(0.5)  # beams, joists, posts, stair bodies, backing walls
	_wood_door = _wood(0.75)
	_wood_crate = _wood(0.9)
	_unit_box = BoxMesh.new()
	_plank_mesh = _make_plank_mesh()
	_black = StandardMaterial3D.new()
	_black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_black.albedo_color = Color.BLACK
	_sphere = SphereMesh.new()
	_sphere.radius = 1.0
	_sphere.height = 2.0
	_sphere.radial_segments = 12
	_sphere.rings = 6


func _build_room() -> void:
	var h := room_height
	var sw := stair_width / 2.0
	var outer_w := room_width + WALL * 2.0
	var outer_d := room_depth + WALL * 2.0
	# Solid backing walls (collision; dark wood shows through the board gaps).
	_box(Vector3(outer_w, h, WALL), Vector3(0, h / 2, _hd + WALL / 2), _wood_dark, true)
	_box(Vector3(WALL, h, outer_d), Vector3(_hw + WALL / 2, h / 2, 0), _wood_dark, true)
	_box(Vector3(WALL, h, outer_d), Vector3(-_hw - WALL / 2, h / 2, 0), _wood_dark, true)
	var side := _hw - sw + WALL  # north wall, either side of the stair opening
	for s: float in [-1.0, 1.0]:
		_box(Vector3(side, h, WALL), Vector3(s * (sw + side / 2), h / 2, -_hd - WALL / 2), _wood_dark, true)
	_box(Vector3(outer_w, 0.2, outer_d), Vector3(0, h + 0.1, 0), _wood_dark)
	_collider(Vector3(room_width, 0.2, room_depth), Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0)))

	# Plank boards on the walls and ceiling.
	var walls: Array[Transform3D] = []
	_board_wall(Vector3(-_hw, 0, _hd), Vector3(_hw, 0, _hd), 0.0, h, Vector3.FORWARD, walls)
	_board_wall(Vector3(_hw, 0, -_hd), Vector3(_hw, 0, _hd), 0.0, h, Vector3.LEFT, walls)
	_board_wall(Vector3(-_hw, 0, -_hd), Vector3(-_hw, 0, _hd), 0.0, h, Vector3.RIGHT, walls)
	_board_wall(Vector3(-_hw, 0, -_hd), Vector3(-sw, 0, -_hd), 0.0, h, Vector3.BACK, walls)
	_board_wall(Vector3(sw, 0, -_hd), Vector3(_hw, 0, -_hd), 0.0, h, Vector3.BACK, walls)
	_add_planks(walls, _wood_wall)
	var ceiling: Array[Transform3D] = []
	for row in roundi(room_depth / plank_width):
		var w := room_depth / roundi(room_depth / plank_width)
		ceiling.append(_plank(Vector3(0, h - BOARD / 2, -_hd + (row + 0.5) * w), Vector3.RIGHT, Vector3.DOWN, room_width, BOARD, w - 0.012))
	_add_planks(ceiling, _wood_ceiling)

	for z in _spread(_hd, 2.5):  # ceiling beams
		_box(Vector3(room_width, 0.22, 0.2), Vector3(0, h - 0.11, z), _wood_dark)
	var b := BOARD + 0.03  # battens sit on top of the wall boards
	for x in _spread(_hw, 2.0):  # vertical battens on the walls
		_box(Vector3(0.1, h, 0.06), Vector3(x, h / 2, _hd - b), _wood_dark)
		if absf(x) > sw + 0.1:
			_box(Vector3(0.1, h, 0.06), Vector3(x, h / 2, -_hd + b), _wood_dark)
	for z in _spread(_hd, 2.0):
		_box(Vector3(0.06, h, 0.1), Vector3(_hw - b, h / 2, z), _wood_dark)
		_box(Vector3(0.06, h, 0.1), Vector3(-_hw + b, h / 2, z), _wood_dark)
	for x: float in [-1.0, 1.0]:  # corner posts
		for z: float in [-1.0, 1.0]:
			_box(Vector3(0.22, h, 0.22), Vector3(x * (_hw - 0.11), h / 2, z * (_hd - 0.11)), _wood_dark)


func _build_floor() -> void:
	var xforms: Array[Transform3D] = []
	for row in int(room_depth / plank_width):
		var z := -_hd + (row + 0.5) * plank_width
		var pieces: Array[Vector2] = []  # (x0, x1)
		if absf(z) < pit_radius + 0.25:
			var w := sqrt(maxf(0.0, pit_radius * pit_radius - z * z))
			pieces.append(Vector2(-_hw, -w - _rng.randf_range(0.0, pit_raggedness)))
			pieces.append(Vector2(w + _rng.randf_range(0.0, pit_raggedness), _hw))
		else:
			var seam := _rng.randf_range(-_hw * 0.6, _hw * 0.6)
			pieces.append(Vector2(-_hw, seam - 0.005))
			pieces.append(Vector2(seam + 0.005, _hw))
		for piece in pieces:
			var length := piece.y - piece.x
			if length <= 0.0:
				continue
			var center := Vector3((piece.x + piece.y) / 2, -BOARD / 2, z)
			xforms.append(_plank(center, Vector3.RIGHT, Vector3.UP, length, BOARD, plank_width - 0.012))
	_add_planks(xforms, _wood_floor)

	# Joists under the floor; the ones crossing the pit are snapped.
	var r := pit_radius + 0.15
	for x in _spread(_hw, 2.5):
		if absf(x) < r:
			var d := sqrt(r * r - x * x)
			_box(Vector3(0.16, 0.3, _hd - d), Vector3(x, -0.2, -(_hd + d) / 2), _wood_dark)
			_box(Vector3(0.16, 0.3, _hd - d), Vector3(x, -0.2, (_hd + d) / 2), _wood_dark)
		else:
			_box(Vector3(0.16, 0.3, room_depth), Vector3(x, -0.2, 0), _wood_dark)

	# Broken planks dangling into the pit.
	for i in broken_plank_count:
		var a := _rng.randf_range(0.0, TAU)
		var radial := Vector3(cos(a), 0, sin(a))
		var rot := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, _rng.randf_range(0.35, 0.9))
		var outer := radial * pit_radius + Vector3(0, -0.03, 0)
		var broken := _mesh(_plank_mesh, outer - rot.x * 0.35, _wood_floor)
		broken.basis = rot * Basis.from_scale(Vector3(0.7, BOARD, plank_width - 0.03))
		broken.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_stairs() -> void:
	var sw := stair_width / 2.0
	var corridor_len := -_door_z - _hd
	var cz := -_hd - corridor_len / 2
	var h := maxf(_top_y + 2.3, room_height)  # corridor ceiling
	var outer_w := stair_width + WALL * 2
	for s: float in [-1.0, 1.0]:
		_box(Vector3(WALL, h, corridor_len), Vector3(s * (sw + WALL / 2), h / 2, cz), _wood_dark, true)
	_box(Vector3(outer_w, h, WALL), Vector3(0, h / 2, _door_z - WALL / 2), _wood_dark, true)
	_box(Vector3(outer_w, 0.2, corridor_len), Vector3(0, h + 0.1, cz), _wood_dark)
	if h > room_height:
		_box(Vector3(stair_width, h - room_height, WALL), Vector3(0, room_height + (h - room_height) / 2, -_hd - WALL / 2), _wood_dark)

	var walls: Array[Transform3D] = []
	_board_wall(Vector3(-sw, 0, _door_z), Vector3(-sw, 0, -_hd), 0.0, h, Vector3.RIGHT, walls)
	_board_wall(Vector3(sw, 0, _door_z), Vector3(sw, 0, -_hd), 0.0, h, Vector3.LEFT, walls)
	_board_wall(Vector3(-sw, 0, _door_z), Vector3(sw, 0, _door_z), _top_y, h - _top_y, Vector3.BACK, walls)
	_board_wall(Vector3(-sw, 0, -_hd), Vector3(sw, 0, -_hd), room_height, h - room_height, Vector3.FORWARD, walls)
	_add_planks(walls, _wood_wall)
	var ceiling: Array[Transform3D] = []
	var rows := maxi(1, roundi(corridor_len / plank_width))
	for row in rows:
		var w := corridor_len / rows
		ceiling.append(_plank(Vector3(0, h - BOARD / 2, _door_z + (row + 0.5) * w), Vector3.RIGHT, Vector3.DOWN, stair_width, BOARD, w - 0.012))
	_add_planks(ceiling, _wood_ceiling)

	var treads: Array[Transform3D] = []
	for i in step_count:
		var top := (i + 1) * step_rise
		var z := -_hd - (i + 0.5) * step_run
		_box(Vector3(stair_width, top - BOARD, step_run), Vector3(0, (top - BOARD) / 2, z), _wood_dark)
		treads.append(_plank(Vector3(0, top - BOARD / 2, z + 0.015), Vector3.RIGHT, Vector3.UP, stair_width, BOARD, step_run + 0.02))
	_box(Vector3(stair_width, _top_y - BOARD, landing_depth), Vector3(0, (_top_y - BOARD) / 2, _door_z + landing_depth / 2), _wood_dark)
	_collider(Vector3(stair_width, _top_y, landing_depth), Transform3D(Basis.IDENTITY, Vector3(0, _top_y / 2, _door_z + landing_depth / 2)))
	rows = maxi(1, roundi(landing_depth / plank_width))
	for row in rows:
		var w := landing_depth / rows
		treads.append(_plank(Vector3(0, _top_y - BOARD / 2, _door_z + (row + 0.5) * w), Vector3.RIGHT, Vector3.UP, stair_width, BOARD, w - 0.012))
	_add_planks(treads, _wood_floor)

	# Invisible ramp through the step nosings, so the CharacterBody3D can walk the stairs.
	var bottom := Vector3(0, 0, -_hd + step_run)
	var top_edge := Vector3(0, _top_y, _stairs_z0)
	var rot := Basis(Vector3.RIGHT, atan2(_top_y, bottom.z - top_edge.z))
	_collider(Vector3(stair_width, 0.2, bottom.distance_to(top_edge)), Transform3D(rot, (bottom + top_edge) / 2 - rot.y * 0.1))

	# The door you came through, and a weak lamp beside it.
	var door_w := minf(0.9, stair_width - 0.1)
	var door: Array[Transform3D] = []
	for i in 4:
		var x := -door_w / 2 + (i + 0.5) * door_w / 4
		door.append(_plank(Vector3(x, _top_y + 1.0, _door_z + BOARD + 0.03), Vector3.UP, Vector3.BACK, 2.0, 0.06, door_w / 4 - 0.008))
	_add_planks(door, _wood_door)
	_box(Vector3(door_w, 0.12, 0.04), Vector3(0, _top_y + 1.55, _door_z + BOARD + 0.08), _wood_dark)  # cross braces
	_box(Vector3(door_w, 0.12, 0.04), Vector3(0, _top_y + 0.45, _door_z + BOARD + 0.08), _wood_dark)
	_box(Vector3(0.05, 0.05, 0.08), Vector3(minf(0.33, sw - 0.15), _top_y + 1.0, _door_z + BOARD + 0.12), _black)
	# A few candles on the landing by the door, sharing one light.
	_stair_light = OmniLight3D.new()
	_stair_light.position = Vector3(sw - 0.25, _top_y + 0.5, _door_z + 0.4)
	_stair_light.light_color = Color(1.0, 0.72, 0.42)
	_stair_light.omni_range = 5.0
	add_child(_stair_light)
	var landing := _add_candle_group(_stair_light, LightKind.LANDING)
	_spawn_candle(self, Vector3(sw - 0.15, _top_y, _door_z + 0.2), candle_size * 1.2, landing)
	_spawn_candle(self, Vector3(sw - 0.3, _top_y, _door_z + 0.15), candle_size * 0.85, landing)
	_spawn_candle(self, Vector3(-sw + 0.15, _top_y, _door_z + 0.25), candle_size, landing)


func _build_props() -> void:
	# Corner clutter, placed relative to the south corners so it follows the room size.
	var crate := _wood_crate
	var sx := -_hw
	var sz := _hd
	for c: Vector4 in [Vector4(0.7, 0, -0.7, 0.7), Vector4(1.55, 0, -0.6, 0.6), Vector4(0.7, 0.7, -0.7, 0.5)]:
		_box(Vector3.ONE * c.w, Vector3(sx + c.x, c.y + c.w / 2, sz + c.z), crate, true)
		_prop_spots.append(Vector2(sx + c.x, sz + c.z))
	_box(Vector3.ONE * 0.65, Vector3(_hw - 0.7, 0.325, -_hd + 0.8), crate, true)
	_prop_spots.append(Vector2(_hw - 0.7, -_hd + 0.8))
	var barrel := CylinderMesh.new()  # unit size, scaled so the grain runs vertically
	barrel.top_radius = 0.5
	barrel.bottom_radius = 0.5
	barrel.height = 1.0
	for p: Vector2 in [Vector2(-0.7, -0.7), Vector2(-0.65, -1.45), Vector2(-1.45, -0.65)]:
		var pos := Vector3(_hw + p.x, 0.45, _hd + p.y)
		_mesh(barrel, pos, _wood_crate, null, Basis.from_scale(Vector3(0.64, 0.9, 0.64)))
		_collider(Vector3(0.64, 0.9, 0.64), Transform3D(Basis.IDENTITY, pos))
		_prop_spots.append(Vector2(pos.x, pos.z))


func _build_chandelier() -> void:
	_chandelier = Node3D.new()
	_chandelier.position = Vector3(0, room_height, 0)  # pivot at the ceiling so it can sway
	add_child(_chandelier)
	var ring_y := -chandelier_drop
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.08, 0.07, 0.06)
	iron.metallic = 0.6
	iron.roughness = 0.5
	var chain := CylinderMesh.new()
	chain.top_radius = 0.015
	chain.bottom_radius = 0.015
	chain.height = chandelier_drop
	_mesh(chain, Vector3(0, ring_y / 2, 0), iron, _chandelier)
	var ring := TorusMesh.new()
	ring.inner_radius = chandelier_radius - 0.03
	ring.outer_radius = chandelier_radius + 0.03
	_mesh(ring, Vector3(0, ring_y, 0), iron, _chandelier)
	var spoke := BoxMesh.new()
	spoke.size = Vector3(chandelier_radius * 2, 0.03, 0.03)
	_mesh(spoke, Vector3(0, ring_y, 0), iron, _chandelier)
	_mesh(spoke, Vector3(0, ring_y, 0), iron, _chandelier, Basis(Vector3.UP, PI / 2))

	_chandelier_light = OmniLight3D.new()
	_chandelier_light.position = Vector3(0, ring_y + 0.15, 0)
	_chandelier_light.light_color = light_color
	_chandelier_light.omni_range = light_range
	_chandelier_light.shadow_enabled = true
	_chandelier.add_child(_chandelier_light)
	var group := _add_candle_group(_chandelier_light, LightKind.CHANDELIER)
	for i in candle_count:
		var a := TAU * i / candle_count
		var p := Vector3(cos(a) * chandelier_radius, ring_y + 0.015, sin(a) * chandelier_radius)
		_spawn_candle(_chandelier, p, chandelier_candle_size, group)


## Room candles in clusters: mostly along the walls, sometimes on the pit's
## rim, never on the stairs' landing zone, the props, or each other.
func _build_candles() -> void:
	var sw := stair_width / 2.0
	var tries := 0
	while _candle_spots.size() < candle_group_count and tries < 300:
		tries += 1
		var p: Vector2
		if _rng.randf() < 0.25:  # on the rim of the pit
			var a := _rng.randf_range(0.0, TAU)
			p = Vector2(cos(a), sin(a)) * (pit_radius + 0.55)
		else:  # along a wall
			var inset := _rng.randf_range(0.35, 0.8)
			match _rng.randi_range(0, 3):
				0: p = Vector2(_rng.randf_range(-_hw + 0.6, _hw - 0.6), _hd - inset)
				1: p = Vector2(_rng.randf_range(-_hw + 0.6, _hw - 0.6), -_hd + inset)
				2: p = Vector2(_hw - inset, _rng.randf_range(-_hd + 0.6, _hd - 0.6))
				_: p = Vector2(-_hw + inset, _rng.randf_range(-_hd + 0.6, _hd - 0.6))
		if absf(p.x) < sw + 0.8 and p.y < -_hd + 2.0:  # foot of the stairs
			continue
		if _too_close(p, _prop_spots, 1.1) or _too_close(p, _candle_spots, 2.5):
			continue
		_candle_spots.append(p)

	for spot in _candle_spots:
		var light := OmniLight3D.new()
		light.position = Vector3(spot.x, 0.45, spot.y)
		light.omni_range = candle_light_range
		add_child(light)
		var group := _add_candle_group(light, LightKind.ROOM)
		var count := _rng.randi_range(candles_per_group.x, maxi(candles_per_group.x, candles_per_group.y))
		var placed: Array[Vector2] = []
		var spread := 0.12 + 0.04 * count
		for attempt in count * 15:
			if placed.size() >= count:
				break
			var q := spot + _rand_in_disk(spread)
			if _too_close(q, placed, 0.11) or Vector2(q.x, q.y).length() < pit_radius + 0.25:
				continue
			placed.append(q)
			# A few tall ones and many small ones.
			var size := candle_size * (_rng.randf_range(1.3, 1.7) if _rng.randf() < 0.25 else _rng.randf_range(0.7, 1.15))
			_spawn_candle(self, Vector3(q.x, 0.0, q.y), size, group)


func _too_close(p: Vector2, spots: Array[Vector2], distance: float) -> bool:
	for s in spots:
		if s.distance_to(p) < distance:
			return true
	return false


func _add_candle_group(light: OmniLight3D, kind: LightKind) -> int:
	light.shadow_enabled = light.shadow_enabled and kind == LightKind.CHANDELIER
	_candle_groups.append({
		"light": light, "kind": kind, "candles": [] as Array[int],
		"phase": _rng.randf_range(0.0, 100.0), "speed": _rng.randf_range(0.75, 1.35),
	})
	return _candle_groups.size() - 1


func _spawn_candle(parent: Node3D, pos: Vector3, size: float, group: int) -> void:
	var root: Node3D = candle_model.instantiate()
	root.position = pos
	root.rotation.y = _rng.randf_range(0.0, TAU)
	root.scale = Vector3.ONE * size
	parent.add_child(root)
	var wax_mat: StandardMaterial3D = null
	var body := root.find_child("Candle", true, false) as MeshInstance3D
	if body:
		for s in body.mesh.get_surface_count():
			var m := body.mesh.surface_get_material(s)
			if m and m.resource_name == "candle_wax":
				wax_mat = m.duplicate()  # each candle glows on its own
				body.set_surface_override_material(s, wax_mat)
	var flame := root.find_child("Flame", true, false) as MeshInstance3D
	var flame_mat := ShaderMaterial.new()
	flame_mat.shader = FLAME_SHADER
	flame_mat.set_shader_parameter("seed", _rng.randf_range(0.0, 100.0))
	if flame:
		var src := flame.mesh.surface_get_material(0) as BaseMaterial3D
		if src:
			flame_mat.set_shader_parameter("flame_tex", src.albedo_texture)
		flame.material_override = flame_mat
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_candle_groups[group].candles as Array[int]).append(_candles.size())
	_candles.append({
		"root": root, "flame": flame, "flame_mat": flame_mat, "wax_mat": wax_mat, "group": group,
		"state": CandleState.LIT, "t0": 0.0, "dur": 1.0, "level": 1.0,
		"phase": _rng.randf_range(0.0, TAU), "lean": -1.0 if _rng.randf() < 0.5 else 1.0,
	})


func _build_pit() -> void:
	var blocker := CylinderShape3D.new()  # you can't walk into the pit
	blocker.radius = pit_radius + 0.15
	blocker.height = room_height + pit_depth
	var cs := CollisionShape3D.new()
	cs.shape = blocker
	cs.position = Vector3(0, (room_height - pit_depth) / 2, 0)
	_static.add_child(cs)

	_pit_light = OmniLight3D.new()  # sickly glow from the pit once it wakes
	_pit_light.position = Vector3(0, 0.2, 0)
	_pit_light.light_color = Color(0.75, 0.8, 0.3)
	_pit_light.omni_range = pit_radius + 4.0
	_pit_light.light_energy = 0.0
	add_child(_pit_light)

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = eye_color
	_eye_mat.emission_enabled = true
	_eye_mat.emission = eye_color
	_eye_mat.emission_energy_multiplier = _eye_energy(eye_color)

	# Base eyes, then a hidden reserve that effects can open (eye_count).
	var reserve := ceili(pit_eye_count * eye_reserve)
	var base_order: Array[int] = []
	var reserve_order: Array[int] = []
	for i in pit_eye_count + reserve:
		var big := i < 2  # the first two are the huge deep ones
		var p := _rand_in_disk(pit_radius * (0.5 if big else 0.85))
		var size := _rng.randf_range(0.3, 0.42) if big else _rng.randf_range(0.07, 0.2)
		var y := _rng.randf_range(-pit_depth, -pit_depth * 0.7) if big else _rng.randf_range(-pit_depth * 0.7, -0.35)
		_add_eye(Vector3(p.x, y, p.y), size, _rng.randf_range(0.0, 0.6), -1)
		var idx := _eyes.size() - 1
		if i < pit_eye_count:
			base_order.append(idx)
		else:
			reserve_order.append(idx)
			_eyes[idx].presence = 0.0
	base_order.shuffle()
	reserve_order.shuffle()
	_base_eyes = pit_eye_count
	_eye_order = base_order + reserve_order


## Emission strength that gives `color` the brightness `eye_glow`.
func _eye_energy(color: Color) -> float:
	var c := color.srgb_to_linear()
	return eye_glow / maxf(c.r + c.g + c.b, 0.05)


func _add_eye(pos: Vector3, size: float, delay: float, tentacle: int) -> void:
	var pivot := Node3D.new()  # turns to face the camera
	pivot.position = pos
	add_child(pivot)
	var ball: Node3D  # scaled for size; -Z faces the camera
	if eye_model:
		ball = eye_model.instantiate() as Node3D
		pivot.add_child(ball)
		(ball.get_node("Eyeball") as MeshInstance3D).material_override = _eye_mat
		(ball.get_node("Slit") as MeshInstance3D).material_override = _black
	else:
		ball = _mesh(_sphere, Vector3.ZERO, _eye_mat, pivot)
		var pupil := _mesh(_sphere, Vector3(0, 0, -0.93), _black, ball)  # vertical slit
		pupil.scale = Vector3(0.16, 0.75, 0.12)
	ball.visible = false
	_rng.randf()  # two draws that used to time the blinking; kept so the seeded layout stays the same
	_rng.randf()
	_eyes.append({
		"pivot": pivot, "ball": ball, "size": size, "delay": delay, "tentacle": tentacle, "pos": pos,
		"presence": 1.0,
	})


func _build_tentacles() -> void:
	# Measure the model once; per-bone weights depend only on the bone count.
	var probe := tentacle_model.instantiate()
	var src := _find_mesh_instance(probe).mesh
	var aabb := src.get_aabb()
	_tentacle_len = aabb.size.y
	_tentacle_radius = maxf(aabb.size.x, aabb.size.z) / 2.0
	# Bake UV2 = (along 0..1 base to tip, around 0..1) from the rest pose, for the skin shader.
	_tentacle_mesh = ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv2 := PackedVector2Array()
		uv2.resize(verts.size())
		for i in verts.size():
			var v := verts[i]
			uv2[i] = Vector2((v.y - aabb.position.y) / aabb.size.y, atan2(v.z, v.x) / TAU + 0.5)
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		var flags: int = src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		_tentacle_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	probe.free()

	_tent_mat = ShaderMaterial.new()
	_tent_mat.shader = TENTACLE_SHADER

	# Base tentacles first, then a hidden reserve that effects can bring out
	# (tentacle_count). The order list decides who comes out / goes back first.
	var floor_reserve := ceili(floor_tentacle_count * tentacle_reserve)
	var pit_reserve := ceili(pit_tentacle_count * tentacle_reserve)
	_spawn_floor_tentacles(floor_tentacle_count, false)
	_spawn_pit_tentacles(pit_tentacle_count, 0.0, false)
	_base_tentacles = _tentacles.size()
	_spawn_floor_tentacles(floor_reserve, true)
	_spawn_pit_tentacles(pit_reserve, 0.5, true)  # in the gaps between the base ones
	var base_order: Array[int] = []
	var reserve_order: Array[int] = []
	for i in _tentacles.size():
		(base_order if i < _base_tentacles else reserve_order).append(i)
	base_order.shuffle()
	reserve_order.shuffle()
	_tentacle_order = base_order + reserve_order


func _spawn_floor_tentacles(count: int, reserve: bool) -> void:
	var tries := 0
	var floor_count := 0
	var mx := _hw - 1.1
	var mz := _hd - 1.1
	while floor_count < count and tries < count * 40:
		tries += 1
		var p := Vector2(_rng.randf_range(-mx, mx), _rng.randf_range(-mz, mz))
		if p.length() < pit_radius + 0.7:
			continue
		if absf(p.x) < stair_width / 2 + 0.7 and p.y < -_hd + 2.2:  # keep the foot of the stairs clear
			continue
		var crowded := _too_close(p, _candle_spots, 1.0) or _too_close(p, _prop_spots, 0.9)
		for tent in _tentacles:
			var b: Vector3 = tent.base
			if Vector2(b.x, b.z).distance_to(p) < (1.0 if reserve else 1.4):
				crowded = true
		if crowded:
			continue
		var lean_dir := (Vector3(-p.x, 0, -p.y).normalized() * 0.5 + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))).normalized()
		var length := floor_tentacle_length * _rng.randf_range(0.75, 1.25)
		_add_tentacle(Vector3(p.x, 0, p.y), lean_dir, 1.0, length, _rng.randf_range(0.75, 1.15), reserve)
		floor_count += 1


## Big ones rising out of the pit from a wide ring (not one point), each leaning
## outward and a bit sideways so their lines never meet at a single centre.
## `offset` shifts them around the ring (0.5 = in the gaps of another set).
func _spawn_pit_tentacles(count: int, offset: float, reserve: bool) -> void:
	for i in count:
		var a := TAU * (i + offset) / maxi(count, 1) + _rng.randf_range(-0.25, 0.25)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var lean_dir := (dir + side * _rng.randf_range(-0.7, 0.7)).normalized()
		var depth := pit_depth * _rng.randf_range(0.6, 0.9)
		var length := pit_tentacle_length * _rng.randf_range(0.85, 1.15)
		_add_tentacle(dir * pit_radius * pit_tentacle_ring + Vector3(0, -depth, 0), lean_dir, 1.1, length, _rng.randf_range(1.3, 1.8), reserve)


func _add_tentacle(base: Vector3, lean_dir: Vector3, lean_k: float, length: float, thick: float, reserve := false) -> void:
	var root: Node3D = tentacle_model.instantiate()
	root.visible = false
	add_child(root)
	var skin := _find_mesh_instance(root)
	skin.mesh = _tentacle_mesh  # same mesh + baked UV2; keeps the model's skin/skeleton
	skin.material_override = _tent_mat
	var skel := _find_skeleton(root)
	var bones := _bone_chain(skel)
	var rests := PackedFloat32Array()
	var arc := PackedFloat32Array()  # each bone's position along the model, 0 = base .. ~1 = tip
	var along := 0.0
	for b in bones:
		rests.append(skel.get_bone_rest(b).origin.length())
		along += rests[rests.size() - 1]
		arc.append(along / _tentacle_len)
	var idx := _tentacles.size()
	_tentacles.append({
		"root": root, "skel": skel, "bones": bones, "rests": rests, "arc": arc,
		"base": base, "lean_dir": lean_dir, "lean_k": lean_k, "length": length, "thick": thick,
		"phase": _rng.randf_range(0.0, TAU), "delay": 0.0, "delay0": _rng.randf_range(0.0, 0.5),
		"rand": Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)),
		"grow": 0.0, "eye_pos": base, "eye_size": 0.0, "clock": _rng.randf_range(0.0, 10.0),
		"retreat_t0": -1.0, "retreat_dur": 1.0, "stutter": false,
		"presence": 0.0 if reserve else 1.0,  # 0..1, driven by effects (tentacle_count)
		"appear_k": _rng.randf_range(0.7, 1.3),  # each one comes/goes at its own pace
	})
	if idx % 2 == 0:
		_add_eye(base, 0.0, 0.0, idx)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


## Bone indices from the root bone to the tip (follows the first child each step).
func _bone_chain(skel: Skeleton3D) -> Array[int]:
	var chain: Array[int] = []
	var roots := skel.get_parentless_bones()
	if roots.is_empty():
		return chain
	var b := roots[0]
	while true:
		chain.append(b)
		var children := skel.get_bone_children(b)
		if children.is_empty():
			break
		b = children[0]
	return chain


func _rand_in_disk(radius: float) -> Vector2:
	var a := _rng.randf_range(0.0, TAU)
	return Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * radius


func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.floor_snap_length = 0.4
	# Steep stair settings still have to be walkable (the ramp's slope = rise / run).
	_player.floor_max_angle = maxf(deg_to_rad(45.0), atan2(step_rise, step_run) + deg_to_rad(5.0))
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = eye_height + 0.15
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position.y = cap.height / 2
	_player.add_child(cs)
	_head = Node3D.new()
	_head.position.y = eye_height
	_player.add_child(_head)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.05
	_head.add_child(_cam)
	_player.position = Vector3(0, _top_y + 0.05, _door_z + minf(0.6, landing_depth / 2))
	_player.rotation.y = PI  # face down the stairs (+Z)
	add_child(_player)
	_cam.make_current()


## The five full-screen passes on their own CanvasLayer below the dialog UI.
## A BackBufferCopy before each pass makes it read the previous pass's result.
func _build_post() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0  # the dialog/prompt UI is on layer 1, so text stays clean
	add_child(layer)
	for def: Dictionary in POST_PASSES:
		var copy := BackBufferCopy.new()
		copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		layer.add_child(copy)
		var mat := ShaderMaterial.new()
		mat.shader = def.shader
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.material = mat
		layer.add_child(rect)
		_post.append({"rect": rect, "copy": copy, "mat": mat, "def": def})
	_update_post()


func _update_post() -> void:
	for p in _post:
		var def: Dictionary = p.def
		var on: bool = get(def.toggle) and not _post_bypass
		(p.rect as ColorRect).visible = on
		(p.copy as BackBufferCopy).visible = on
		if not on:
			continue
		var mat: ShaderMaterial = p.mat
		var params: Dictionary = def.params
		for uniform: String in params:
			mat.set_shader_parameter(uniform, get(params[uniform]))


## The handwritten line: one TextureRect on its own layer above the
## post-processing and dialog, so it stays crisp and independent of the demo.
func _build_handwriting() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_handwriting_mat = ShaderMaterial.new()
	_handwriting_mat.shader = HANDWRITING_SHADER
	_handwriting = TextureRect.new()
	_handwriting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_handwriting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_handwriting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_handwriting.material = _handwriting_mat
	_handwriting.visible = false
	layer.add_child(_handwriting)


func _update_handwriting(delta: float) -> void:
	var target := 1.0 if _handwriting_shown else 0.0
	_handwriting_reveal = move_toward(_handwriting_reveal, target, delta / maxf(handwriting_fade_time, 0.01))
	_handwriting.visible = _handwriting_reveal > 0.0 and not handwriting_styles.is_empty()
	if not _handwriting.visible:
		return
	var tex := handwriting_styles[posmod(handwriting_style, handwriting_styles.size())]
	_handwriting.texture = tex
	var screen := get_viewport().get_visible_rect().size
	var tex_size := tex.get_size()
	var size := Vector2(screen.x * handwriting_width, screen.x * handwriting_width * tex_size.y / tex_size.x)
	_handwriting.size = size
	_handwriting.position = screen * handwriting_position - size / 2.0
	var m := _handwriting_mat
	m.set_shader_parameter("reveal", _handwriting_reveal)
	m.set_shader_parameter("wipe", handwriting_wipe)
	m.set_shader_parameter("ink_color", handwriting_ink_color)
	m.set_shader_parameter("ink_tint", handwriting_ink_tint)
	m.set_shader_parameter("brightness", handwriting_brightness)
	m.set_shader_parameter("edge_soften", handwriting_edge_soften)
	m.set_shader_parameter("glow_color", handwriting_glow_color)
	m.set_shader_parameter("glow_strength", handwriting_glow)
	m.set_shader_parameter("glow_radius", handwriting_glow_radius)
	m.set_shader_parameter("halo", handwriting_halo)
	m.set_shader_parameter("pulse", handwriting_pulse)


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.15
	_panel.anchor_right = 0.85
	_panel.anchor_top = 0.7
	_panel.anchor_bottom = 0.93
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.8)
	sb.border_color = Color(0.55, 0.45, 0.1)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(20)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.hide()
	ui.add_child(_panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("font_size", 28)
	_text.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	box.add_child(_text)
	_hint = Label.new()
	_hint.text = "click / space"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	box.add_child(_hint)

	_button = Button.new()
	_button.text = "Sacrifice"
	_button.anchor_left = 0.5
	_button.anchor_right = 0.5
	_button.anchor_top = 0.5
	_button.anchor_bottom = 0.5
	_button.offset_left = -140
	_button.offset_right = 140
	_button.offset_top = -28
	_button.offset_bottom = 28
	_button.add_theme_font_size_override("font_size", 26)
	_button.hide()
	_button.pressed.connect(_on_sacrifice)
	ui.add_child(_button)

	_prompt = Label.new()
	_prompt.anchor_right = 1.0
	_prompt.anchor_top = 0.6
	_prompt.anchor_bottom = 0.66
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	ui.add_child(_prompt)
	add_child(preload("res://scenes/ui/pause_menu.tscn").instantiate())  # Esc: Resume / Settings / Main Menu  # jakub

	var top := CanvasLayer.new()  # above the post-processing and the handwriting
	top.layer = 10
	add_child(top)
	_red = ColorRect.new()
	_red.set_anchors_preset(Control.PRESET_FULL_RECT)
	_red.color = Color(0.55, 0.0, 0.02, 0.0)
	_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_red.hide()
	top.add_child(_red)


## Wooden footsteps while walking on the floor (one of footsteps/wood_01–05 every `step_length` m).
func _footsteps(delta: float) -> void:
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	if speed < 0.1 or not _player.is_on_floor():
		_step_dist = step_length * 0.6  # the first step comes soon after starting to walk
		return
	_step_dist += speed * delta
	if _step_dist >= step_length:
		_step_dist = 0.0
		AudioManager.play_sfx("footsteps/wood_%02d" % randi_range(1, 5), -8.0)
