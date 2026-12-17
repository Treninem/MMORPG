extends "res://Код/Меню.gd"
func enter(fresh):
 if fresh:
  for key in ["grotto_active","grotto_ooze_fallen","grotto_surface_return"]:
   if get_tree().has_meta(key):get_tree().remove_meta(key)
 super.enter(fresh)
