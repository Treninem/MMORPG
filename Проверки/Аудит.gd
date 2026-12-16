extends SceneTree
var w
func _initialize():run.call_deferred()
func shot(s):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Документы/"+s+".png"))
 print(s," ",w.hero.position if w else Vector3.ZERO," FPS ",Engine.get_frames_per_second())
var found={}
func record():
 var zones=[]
 if w.crypt:zones.append(w.terrain.get_node("Склеп"))
 else:
  for c in w.terrain.active.values():
   for child in c.get_children():
    if child.name.begins_with("Чанк_"):zones.append(child)
 for zone in zones:
  for obj in zone.get_children():
   var id=str(obj.name)
   var pt=obj.global_position
   var visible=w.cam.is_position_in_frustum(pt+Vector3.UP*.45) and obj.is_visible_in_tree() and obj.find_children("*","MeshInstance3D",true,false).size()>0
   if not found.has(id):found[id]=[pt.x,pt.y,pt.z,obj.scene_file_path,false]
   if visible:found[id][4]=true
 var f=FileAccess.open(ProjectSettings.globalize_path("res://../Документы/замеры.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify(found))
 f.close()
func click(x,z):
 var e=InputEventMouseButton.new()
 e.position=w.cam.unproject_position(Vector3(x,0,z))
 e.button_index=2
 e.pressed=true
 w._unhandled_input(e)
 print("CLICK ",x," ",z," ",w.path)
func walk(x,z):
 var dest=Vector3(x,0,z)
 w.route(dest)
 var n=0
 while w.path.size() and n<850:
  await physics_frame
  n+=1
 record()
 print("GO ",x,",",z," ",w.hero.position," ",w.hero.is_on_floor()," ",w.terrain.last)
 if n>=850:
  await shot("Стоп")
  quit(1)
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var menu=current_scene
 menu.options(2)
 menu.listen(11)
 menu.swap(menu.defaults.duplicate(),-1,KEY_U)
 menu.commit()
 var cfg=ConfigFile.new()
 cfg.load(menu.settings_file)
 print("REBIND ",cfg.get_value("game","keys")[11]==KEY_U)
 menu.cfg.set_value("game","keys",menu.defaults)
 menu.commit()
 menu.create()
 menu.entry.text="Вера"
 menu.body.select(1)
 menu.show_body(1)
 menu.entry.text_changed.emit(menu.entry.text)
 for i in 60:await process_frame
 await shot("Героиня")
 menu.enter(true)
 await scene_changed
 w=current_scene
 for i in 45:await physics_frame
 await shot("Поляна")
 click(0,-6)
 for i in 8:await physics_frame
 click(-5,-4)
 for i in 130:await physics_frame
 print("STOP ",w.hero.position,w.hero.velocity)
 w.action(3)
 print("PICK ",w.bag)
 Engine.time_scale=4
 for v in [[0,-26],[-10,-52],[-8,-82],[5,-112],[16,-131],[24,-149],[40,-166],[42,-174]]:
  await walk(v[0],v[1])
 await shot("Дубки")
 w.panel.command(KEY_TAB)
 await shot("Умения")
 w.panel.command(KEY_TAB)
 w.panel.big_map()
 await shot("Карта маршрута")
 w.panel.close()
 await walk(40,-178)
 for v in [[29,-185,1],[54,-176,2],[19,-200,3],[24,-214,4],[62,-208,5],[65,-196,6],[63,-149,7],[15,-174,8],[72,-165,9]]:
  if w.hero.position.distance_to(Vector3(v[0],0,v[1]))>44:await walk(40,-179)
  await walk(v[0],v[1])
  await shot("H0"+str(v[2]))
 await walk(41,-172)
 await shot("Улица")
 w.panel.hide()
 w.hud.hide()
 await shot("Фон")
 w.set_physics_process(false)
 w.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 w.cam.size=100
 w.cam.far=240
 w.cam.position=Vector3(42,120,-185)
 w.cam.rotation_degrees=Vector3(-90,0,0)
 var layer=CanvasLayer.new()
 w.add_child(layer)
 for road in w.terrain.roads:
  var line=Line2D.new()
  layer.add_child(line)
  line.width=2
  line.default_color=Color.GOLD
  for pt in road[1]:line.add_point(w.cam.unproject_position(Vector3(pt.x,0,pt.y)))
 for node in w.find_children("*","Node3D",true,false):
  if not node.get_parent().name.begins_with("Чанк_"):continue
  var l=Label.new()
  l.text=node.name
  l.position=w.cam.unproject_position(node.position)
  l.add_theme_constant_override("outline_size",6)
  layer.add_child(l)
 await shot("Оси")
 layer.queue_free()
 w.panel.show()
 w.hud.show()
 w.cam.projection=Camera3D.PROJECTION_PERSPECTIVE
 w.set_physics_process(true)
 w.follow()
 for v in [[43,-160],[51,-140],[74,-133],[96,-128],[110,-125],[84,-131],[60,-137],[43,-160],[24,-149],[-4,-151],[-26,-155],[-40,-157],[-65,-168],[-90,-181],[-105,-191],[-130,-220],[-150,-234],[-164,-243]]:
  await walk(v[0],v[1])
 await shot("Порог")
 w.action(3)
 await scene_changed
 w=current_scene

 await walk(0,-3)
 await shot("Развилка")
 await walk(-15,-3)
 await walk(-16,-6)
 w.action(3)
 print("BONE ",w.bag)
 w.panel.inventory()
 await shot("Кости")
 w.panel.drop_quick(Vector2.ZERO,"health",6)
 w.hp=80
 w.panel.consume(6)
 print("POTION ",w.hp," ",w.bottles," ",w.panel.quick)
 await process_frame
 w.panel.close()
 await walk(-15,-18)
 await walk(-15,-20)
 w.action(3)
 await walk(-15,-36)
 await walk(-14,-39)
 await walk(-15,-18)
 await walk(-15,-3)
 await walk(0,-3)
 await walk(0,-23)
 await walk(0,-38)
 await shot("Дверь закрыта")
 w.route(Vector3(0,-3,-44))
 print("BLOCK ",w.path.back() if w.path else "stopped")
 w.path.clear()
 await walk(0,-20)
 await walk(0,-3)
 await walk(15,-3)
 await walk(15,-18)
 await walk(15,-20)
 w.action(3)
 print("GATE ",w.terrain.gate_open)
 await walk(15,-36)
 await walk(16,-38)
 await walk(15,-18)
 await walk(15,-3)
 await walk(0,-3)
 await walk(0,-30)
 await walk(0,-38)
 await shot("Ворота")
 await walk(0,-53)
 Engine.time_scale=1
 for i in 65:await physics_frame
 await shot("Арена")
 print("WIDTH ",2*w.cam.position.distance_to(w.hero.position)*tan(deg_to_rad(w.cam.fov/2))*1.77778)
 w.panel.big_map()
 await shot("КартаСклепа")
 w.panel.close()
 w.action(1)
 for i in 10:await physics_frame
 print("CAST ",w.mp,w.anim.current_animation)
 Engine.time_scale=3
 for i in 12:
  if not w.target:break
  w.action(1 if w.mp>=10 else 0)
  for n in 19:await physics_frame
 print("BOSS ",is_instance_valid(w.terrain.get_node_or_null("Склеп/Босс")))
 await walk(0,-30)
 await walk(0,-4)
 await walk(0,11)
 w.action(3)
 await scene_changed
 print("RETURN ",current_scene.crypt)
 quit()
