@tool
class_name ShoggothMeeting
extends Resource
## One meeting with the shoggoth. Each list is a sequence of speech bubbles,
## played in order; press + in the Inspector to add a bubble, drag to reorder.
##
## Flow: before -> (hand over the item) -> if_real OR if_fake -> after.
## Without an item (meeting 1) it is just `before`.
## On the last meeting of a ShoggothMonologue, `after` is replaced by the
## ending (good / neutral / bad) chosen by the number of fakes.

## Only for you, shown in the Inspector and the playtest prompt.
@export var title := "Meeting"
## What the shoggoth gets if you bring the real thing, e.g. "book". Empty = this meeting has no item.
@export var item_real := ""
## What it gets if you bring a fake, e.g. "newspaper".
@export var item_fake := ""
## Bubbles before you hand the item over (or the whole meeting, if there's no item).
@export_multiline var before := PackedStringArray()
## Reaction if you brought the real thing.
@export_multiline var if_real := PackedStringArray()
## Reaction if you brought a fake.
@export_multiline var if_fake := PackedStringArray()
## Both branches continue here: usually the next demand.
@export_multiline var after := PackedStringArray()


func has_item() -> bool:
	return item_real != "" or item_fake != ""
