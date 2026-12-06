@tool
class_name ShoggothMonologue
extends Resource
## Everything the shoggoth says over the whole game: a list of meetings, and
## the three endings that follow the last meeting's branch instead of its
## `after`. Edit it in the Inspector (content/cellar/shoggoth_monologue.tres).
##
## Use:
##   var seq := monologue.sequence(meeting_index, brought_real)
##   # seq.before: bubbles before handing over the item
##   # seq.item:   what is handed over ("" = no item, skip the hand-over)
##   # seq.after:  the branch for that item + `after`, or + the ending
##   # seq.ending: Ending.NONE unless this is the last meeting

enum Ending { NONE, GOOD, NEUTRAL, BAD }

## Matches [tag] and [/tag] in bubble text.
const TAG_PATTERN := "\\[(/?)([A-Za-z0-9_]+)\\]"
## Tags the basement scene handles itself (screen events, not effects): `[slash]` = the shoggoth
## strikes the player (red flash, cut sound, jolt) before the next bubble. # jakub
const SCREEN_TAGS: Array[String] = ["slash"]

@export var meetings: Array[ShoggothMeeting] = []
## Emotions and actions, started from bubbles with [tag] (and ended with [/tag]).
@export var effects: Array[ShoggothEffect] = []

@export_group("Endings (after the last meeting)")
## Fakes at or above this give the good ending. (doc/design_jakub.md: 4 / 4)
@export var good_min_fakes := 4
## Fakes at or below this give the bad ending; anything between is neutral. (doc: 0)
@export var bad_max_fakes := 0
@export_multiline var good_ending := PackedStringArray()
@export_multiline var neutral_ending := PackedStringArray()
@export_multiline var bad_ending := PackedStringArray()


## `meeting_index` is 0-based. `brought_real[i]` says whether the real item was
## brought to meeting i (meetings without an item ignore it; missing = real).
func sequence(meeting_index: int, brought_real: Array[bool]) -> Dictionary:
	var m := meetings[clampi(meeting_index, 0, meetings.size() - 1)]
	var real := _real_at(meeting_index, brought_real)
	var after := PackedStringArray()
	var ending := Ending.NONE
	if m.has_item():
		after.append_array(m.if_real if real else m.if_fake)
	if meeting_index >= meetings.size() - 1:
		ending = ending_for(count_fakes(brought_real))
		after.append_array(ending_lines(ending))
	else:
		after.append_array(m.after)
	return {
		"title": m.title,
		"before": m.before,
		"item": (m.item_real if real else m.item_fake) if m.has_item() else "",
		"real": real,
		"after": after,
		"ending": ending,
	}


## Fakes brought over the whole game (only meetings that have an item count).
func count_fakes(brought_real: Array[bool]) -> int:
	var fakes := 0
	for i in meetings.size():
		if meetings[i].has_item() and not _real_at(i, brought_real):
			fakes += 1
	return fakes


func ending_for(fakes: int) -> Ending:
	if fakes >= good_min_fakes:
		return Ending.GOOD
	if fakes <= bad_max_fakes:
		return Ending.BAD
	return Ending.NEUTRAL


func ending_lines(ending: Ending) -> PackedStringArray:
	match ending:
		Ending.GOOD:
			return good_ending
		Ending.NEUTRAL:
			return neutral_ending
		Ending.BAD:
			return bad_ending
	return PackedStringArray()


## Splits a bubble into its visible text and its tags:
## {text, starts: PackedStringArray, ends: PackedStringArray}.
## A bubble with only tags has text "" (play the tags, show no box).
static func parse_bubble(bubble: String) -> Dictionary:
	var re := RegEx.create_from_string(TAG_PATTERN)
	var starts := PackedStringArray()
	var ends := PackedStringArray()
	for m in re.search_all(bubble):
		if m.get_string(1) == "/":
			ends.append(m.get_string(2))
		else:
			starts.append(m.get_string(2))
	var text := re.sub(bubble, "", true).strip_edges()
	while text.contains("  "):
		text = text.replace("  ", " ")
	return {"text": text, "starts": starts, "ends": ends}


func find_effect(tag: String) -> ShoggothEffect:
	for e in effects:
		if e and e.tag == tag:
			return e
	return null


## Problems worth fixing in the editor: unknown tags, [/tag] on an action.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var lists := []
	for m in meetings:
		for field in ["before", "if_real", "if_fake", "after"]:
			lists.append(["%s / %s" % [m.title, field], m.get(field)])
	for field in ["good_ending", "neutral_ending", "bad_ending"]:
		lists.append([field, get(field)])
	for entry in lists:
		var bubbles: PackedStringArray = entry[1]
		for i in bubbles.size():
			var parsed := parse_bubble(bubbles[i])
			for t: String in parsed.starts + parsed.ends:
				var e := find_effect(t)
				if e == null and t not in SCREEN_TAGS:
					problems.append("%s, bubble %d: unknown effect [%s]" % [entry[0], i + 1, t])
			for t: String in parsed.ends:
				var e := find_effect(t)
				if e and e.permanent:
					problems.append("%s, bubble %d: [/%s] ends an action, which is permanent" % [entry[0], i + 1, t])
	return problems


func _real_at(i: int, brought_real: Array[bool]) -> bool:
	return brought_real[i] if i < brought_real.size() else true
