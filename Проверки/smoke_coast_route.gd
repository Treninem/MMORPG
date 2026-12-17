extends SceneTree
const Coast=preload("res://Код/МорскойБерег.gd")
var failures:=0
var graphical=false
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("COAST ", "OK " if found else "FAIL ",n)
 if not found:failures+=1
func physics_frames(n:int):
 for i in n:await physics_frame
func snap(name:String):
 if not graphical:return
 for i in 2:await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720),"1280×720 "+name)
 var prefix="before" if has_meta("sea_preview_off") else "after"
 assert(image.save_png(OS.get_environment("COAST_DIR").path_join(prefix).path_join(name+".png"))==OK)
func move_to(w,where:Vector3):
 w.hero.position=Vector3(where.x,w.terrain.ground_y(where.x,where.z)+.04,where.z)
 w.hero.velocity=Vector3.ZERO
 w.path.clear()
 w.chase=false
 w.target=null
 await physics_frames(6)
 w.follow()
func right_click(w,game_pos:Vector3):
 var pos:Vector2=w.cam.unproject_position(game_pos)
 # A single projected ray on the old mesh can miss after streaming. The short isolated
 # baseline crossing works; sample a few nearby screen pixels like a second player click.
 for shift:Vector2 in [Vector2.ZERO,Vector2(3,0),Vector2(-3,0),Vector2(0,5),Vector2(0,-5),Vector2(8,4),Vector2(-8,-4),Vector2(0,12),Vector2(0,-12),Vector2(14,0),Vector2(-14,0)]:
  var probe=pos+shift
  var origin=w.cam.project_ray_origin(probe)
  var ray=PhysicsRayQueryParameters3D.create(origin,origin+w.cam.project_ray_normal(probe)*80,1,[w.hero.get_rid()])
  var hit=w.get_world_3d().direct_space_state.intersect_ray(ray)
  if not hit.is_empty() and hit.position.distance_to(game_pos)<.7:
   if shift!=Vector2.ZERO:print("COAST INPUT slight nearby click ",game_pos," shift ",shift)
   pos=probe
   break
 var mouse=InputEventMouseButton.new()
 mouse.position=pos
 mouse.global_position=pos
 mouse.button_index=MOUSE_BUTTON_RIGHT
 mouse.pressed=true
 root.push_input(mouse,true)
 var release=mouse.duplicate()
 release.pressed=false
 root.push_input(release,true)
func zap(w,x:float,z:float)->Dictionary:
 var state=w.get_world_3d().direct_space_state
 return state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,25,z),Vector3(x,-18,z),1,[w.hero.get_rid()]))
func reach(w,to:Vector2)->bool:
 await physics_frames(6)
 w.follow()
 var h=zap(w,to.x,to.y)
 if h.is_empty():return false
 right_click(w,h.position)
 for f in 180:
  await physics_frame
  if Vector2(w.hero.position.x,w.hero.position.z).distance_to(to)<1.62 and w.path.is_empty(): return true
  if f in [17,84] and w.path.is_empty():
   print("COAST RECLICK ",to," hero ",w.hero.position," prior ",w.panel.destination)
   w.follow()
   right_click(w,h.position)
 print("COAST DEST ",to," clicked ",w.panel.destination," path ",w.path," velocity ",w.hero.velocity)
 return false
func track(w,points:Array)->bool:
 for i in range(points.size()-1):
  var a:Vector2=points[i]
  var b:Vector2=points[i+1]
  var count=ceili(a.distance_to(b)/9.6)
  for j in range(1,count+1):
   var p=a.lerp(b,float(j)/count)
   if not await reach(w,p):
    expect(false,"ПКМ "+str(p)+" ; оказался "+str(w.hero.position))
    return false
  expect(true,"дошёл ПКМ до "+str(b))
 return true
func main():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 return current_scene
func run():
 graphical=DisplayServer.get_name()!="headless"
 if "--coast-before" in OS.get_cmdline_user_args():set_meta("sea_preview_off",true)
 var m=await main()
 m.create()
 m.entry.text="Солёный берег"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 var w=current_scene
 await physics_frames(12)
 if not has_meta("sea_preview_off") and not "--coast-visual" in OS.get_cmdline_user_args():
  await move_to(w,Vector3(136,0,-124))
  var points:Array=[Vector2(136,-124),Vector2(174,-124),Vector2(187,-119)]+Coast.ROAD+[Vector2(250,132)]
  var ok=await track(w,points)
  expect(ok,"реальный ПКМ с западного подхода через мост до конца причала")
  var dock=zap(w,250,130)
  var shelf=zap(w,240,122)
  var deep=zap(w,245,177)
  expect(not dock.is_empty() and dock.position.y>.85,"коллизия настила над морем")
  expect(not shelf.is_empty() and not deep.is_empty() and deep.position.y<shelf.position.y-2.0,"мелководье и более глубокое дно вне русла")
  if ok:
   var saved:Vector3=w.hero.position
   expect(w.save_session(),"сохранение с причала")
   m=await main()
   m.enter(false)
   await scene_changed
   w=current_scene
   await physics_frames(8)
   expect(Vector2(w.hero.position.x,w.hero.position.z).distance_to(Vector2(saved.x,saved.z))<1.6,"загрузка вернула к морю")
   # Save fallback resolves the bare-terrain position; the initial deck must not be clipped.
   expect(w.hero.position.y>.8,"при загрузке остаётся на настиле, не на дне")
   if w.hero.position.y>.8:
    points.reverse()
    expect(await track(w,points),"обратный проход по той же дороге и мосту")
 if graphical:
  w.cam.current=false
  var c=Camera3D.new()
  w.add_child(c)
  c.current=true
  c.projection=Camera3D.PROJECTION_ORTHOGONAL
  c.size=25.
  await move_to(w,Vector3(250,0,105))
  c.position=Vector3(250,15.10,121.)
  c.look_at(Vector3(250,1.10,109.))
  await snap("01_Игровая_камера")
  c.position=Vector3(231,66,136)
  c.look_at(Vector3(227,0,113))
  c.size=99.
  await snap("02_Устье_сверху")
  c.position=Vector3(228,11,101)
  c.look_at(Vector3(253,0,125))
  c.size=46.
  # Optical-axis adjustment for the QA camera: orthographic framing/angle stay fixed.
  var low_pixel=Vector2(960,1030)
  var before_near_y=c.project_ray_origin(low_pixel).y
  c.position+=c.global_basis.z*43.
  var after_near_y=c.project_ray_origin(low_pixel).y
  print("COAST NEAR PLANE Y: ",before_near_y," -> ",after_near_y)
  await snap("03_Причал_слева")
  c.projection=Camera3D.PROJECTION_PERSPECTIVE
  c.fov=61.
  c.position=Vector3(265,6.6,108)
  c.look_at(Vector3(245,1.3,154))
  await snap("04_Открытая_вода_справа")
 print("COAST_FAIL ",failures)
 quit(failures)
