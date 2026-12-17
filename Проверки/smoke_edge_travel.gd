extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(found:bool,what:String):
 print("VIEW ","OK " if found else "FAIL ",what)
 if not found:fails+=1
func shot(name:String):
 if DisplayServer.get_name()=="headless" or OS.get_environment("CAM_SHOTS").is_empty():return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("CAM_SHOTS").path_join(name+".png"))
func xz(w)->Vector2:
 return Vector2(w.hero.position.x,w.hero.position.z)
func click(w,p:Vector2):
 var event:=InputEventMouseButton.new()
 event.pressed=true
 event.button_index=MOUSE_BUTTON_RIGHT
 event.position=w.cam.unproject_position(Vector3(p.x,w.terrain.ground_y(p.x,p.y),p.y))
 root.push_input(event,true)
func open_game(start:Vector3):
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="След по тракту"
 m.prepare_starter()
 m.apply_recommendations()
 m.enter(true)
 set_meta("checkpoint",start)
 await scene_changed
 for i in 12:await physics_frame
 return current_scene
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var short:bool="--short" in OS.get_cmdline_user_args()
 var begin:=Vector3(122.,0.,-124.) if short else Vector3(-2400.,0.,-1700.)
 var goal:=Vector2(268.,-33.) if short else Vector2(2600.,-1700.)
 if short:goal=Vector2(190.,-124.)
 DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-ui.cfg"))
 var w=await open_game(begin)
 var start:=xz(w)
 var area:=root.get_visible_rect()
 var movement:=InputEventMouseMotion.new()
 movement.position=Vector2(area.end.x-3.,area.get_center().y)
 root.push_input(movement,true)
 # Headless has no focused OS window, exercise the same edge handler with the event coordinate.
 w.camera_mouse_seen=true
 for n in 240:
  w.camera_mouse_seen=true
  w.move_edge_camera(.04,movement.position,area)
  await physics_frame
 expect(w.camera_unlocked and w.camera_shown.x>start.x+103. and xz(w).distance_to(start)<.20,"край двигает камеру независимо от героя")
 var stop:=InputEventMouseMotion.new()
 stop.position=area.get_center()
 root.push_input(stop,true)
 for i in 8:await physics_frame
 # Skip thousands of simulated pan pixels here; normal edge scrolling already crossed a real chunk.
 w.camera_shown=goal
 w.camera_wanted=goal
 w.follow()
 for i in 250:
  await physics_frame
  w.move_edge_camera(.075,area.get_center(),area)
  if w.camera_ready_at(goal):break
 expect(w.camera_ready_at(goal) and w.camera_shown.distance_to(goal)<.20 and xz(w).distance_to(start)<.2,"дальний участок загружен для камеры без переноса героя")
 if short:await shot("01 — Свободная камера")
 click(w,goal)
 await physics_frame
 expect(w.far_travel and Vector2(w.command_goal.x,w.command_goal.z).distance_to(goal)<1.2,"один штатный ПКМ запомнил дальнюю цель")
 var space:=InputEventKey.new()
 space.pressed=true
 space.physical_keycode=KEY_SPACE
 root.push_input(space,true)
 await process_frame
 expect(not w.camera_unlocked and w.far_travel,"Пробел возвращает камеру и не отменяет маршрут")
 if not short:Engine.time_scale=5.
 var near_best:=99999.
 for i in (2600 if short else 18000):
  await physics_frame
  near_best=minf(near_best,xz(w).distance_to(goal))
  if not w.far_travel and not w.far_waiting and w.path.is_empty():break
 print("VIEW FIELD start=",start," arrival=",xz(w)," distance remaining=",near_best)
 expect(xz(w).distance_to(goal)<1.4,"один ПКМ довёл героя до дальней цели")
 Engine.time_scale=1.
 if not short:
  w=await open_game(Vector3(122.,0.,-124.))
  var bridge_goal:=Vector2(190.,-124.)
  w.command_route(Vector3(bridge_goal.x,w.terrain.ground_y(bridge_goal.x,bridge_goal.y),bridge_goal.y))
  var used_bridge:=false
  var ever_swimming:=false
  for i in 2300:
   await physics_frame
   if xz(w).x>150. and xz(w).x<166. and absf(xz(w).y+124.)<1.6:used_bridge=true
   ever_swimming=ever_swimming or w.swimming
   if not w.far_travel and w.path.is_empty():break
  print("VIEW BRIDGE arrival=",xz(w)," deck=",used_bridge," swam=",ever_swimming)
  expect(xz(w).distance_to(bridge_goal)<1.4 and used_bridge and not ever_swimming,"дальний маршрут проходит по мосту, а не через глубокую реку")
 if short:await shot("02 — Герой дошёл")
 print("VIEW_FAIL ",fails)
 quit(fails)
