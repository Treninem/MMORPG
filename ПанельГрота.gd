extends "res://Код/Панель.gd"
func _process(dt):
 super._process(dt)
 if is_instance_valid(world.ooze) and world.target==world.ooze and world.ooze.visible:
  status.text="Слизь грота    %d HP"%int(world.ooze.get_meta("hp"))
