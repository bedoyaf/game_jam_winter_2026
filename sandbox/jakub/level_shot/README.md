# level_shot (jakub)

Saves a screenshot of `level_book` at a spawn point, to check layout and zoom without the editor.

```
godot --path . res://sandbox/jakub/level_shot/level_shot.tscn -- --shot=C:/tmp/shot.png --spawn=start --wait=1.5
```

Any other scene: add `--scene=res://scenes/main_menu.tscn`.
Trigger an event first: `--call=_take_book --wait=6` (e.g. the old man walking into the study).
Crouch: `--crouch` (add `--walk` for the crouch walk).
Other act: `--level=res://scenes/outside/level_bones/level_bones.tscn`; any spot: `--x=-1085` (prototype px).
Later story state: `--flag=cinema_2_fled` (repeat for more flags).
