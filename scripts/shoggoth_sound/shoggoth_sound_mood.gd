@tool
class_name ShoggothSoundMood
extends Resource
## One mix of the shoggoth's sound channels: how loud each looping channel is
## (0 = off, 1 = full) while this mood plays. Channels are named after their
## file (e.g. "drone" for drone.wav). A channel left out keeps the default
## mood's volume. `tag` matches the monologue's emotion tags (suspicious, anger...).

@export var tag := "mood"
## Channel name -> intensity 0-1.
@export var volumes: Dictionary[String, float] = {}
