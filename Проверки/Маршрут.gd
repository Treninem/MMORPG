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
 # sample
 print("GO ",x,",",z," ",w.hero.position," ",w.hero.is_on_floor()," ",w.terrain.last)
 if n>=850:
  await shot("Стоп")
  quit(1)
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var menu=current_scene
 menu.create()
 menu.entry.text="Тест"
 menu.enter(true)
 await scene_changed
 w=current_scene
 Engine.time_scale=3
 for pt in [[0,-26],[-10,-52],[-8,-82],[5,-112],[24,-149],[40,-166],[41,-172,"Дорога2"],[29,-185,"Крыльцо2"],[39,-185],[40,-166],[24,-149],[-4,-151],[-40,-157],[-55,-173,"Волк2"],[-67,-178,"Стая2"]]:
  await walk(pt[0],pt[1])
  if pt.size()==3:
   Engine.time_scale=1
   await create_timer(2.).timeout
   await shot(pt[2])
   print("CALLS ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," scale ",root.scaling_3d_scale)
   Engine.time_scale=3
 quit()
