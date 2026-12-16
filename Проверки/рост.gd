extends SceneTree
func _initialize():
 for s in ["graveyard/character-keeper","graveyard/crypt-a","nature/tree_tall","graveyard/brick-wall","fantasy-town/roof-gable-end"]:
  var o=load("res://Ресурсы игры/"+s+".glb").instantiate()
  root.add_child(o)
  var a=AABB()
  for m in o.find_children("*","MeshInstance3D",true,false):
   a=a.merge(m.global_transform*m.get_aabb())
  print(s,a)
  for p in o.find_children("*","AnimationPlayer",true,false): print(p.get_animation_list())
  o.free()
 quit()
