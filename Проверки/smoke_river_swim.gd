extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(found:bool,what:String):
 print("RIVER ","OK " if found else "FAIL ",what)
 if not found:fails+=1
func shot(name:String):
 if DisplayServer.get_name()=="headless" or OS.get_environment("RIVER_SHOTS").is_empty():return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("RIVER_SHOTS").path_join(name+".png"))
func click(w,p:Vector2):
 var event:=InputEventMouseButton.new()
 event.pressed=true
 event.button_index=MOUSE_BUTTON_RIGHT
 event.position=w.cam.unproject_position(Vector3(p.x,w.terrain.ground_y(p.x,p.y),p.y))
 root.push_input(event,true)
func player_xz(w)->Vector2:
 return Vector2(w.hero.position.x,w.hero.position.z)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-ui.cfg"))
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="У реки"
 m.prepare_starter()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 var w=current_scene
 expect(w.anim.has_animation(&"river/stroke") and w.anim.has_animation(&"river/tread"),"свои анимации гребка и удержания на воде")
 var z:=-171.
 var middle:float=w.terrain.rivers.center(z)
 var bank:=Vector2(middle-17.,z)
 w.hero.position=Vector3(bank.x,w.terrain.ground_y(bank.x,bank.y)+.05,bank.y)
 w.follow()
 for i in 12:await physics_frame
 expect(w.terrain.water_depth(bank)<=.08 and w.terrain.water_depth(Vector2(middle,z))>1.0,"выбран сухой берег и глубокое русло")
 await shot("01 — Берег")
 click(w,Vector2(middle,z))
 for i in 480:
  await physics_frame
  if w.swimming and w.terrain.water_depth(player_xz(w))>1.0 and absf(w.hero.position.x-middle)<3.5:break
 expect(w.swimming and w.hero.position.y>w.terrain.terrain_surface_y(w.hero.position.x,w.hero.position.z)+.48,"герой плывёт у поверхности, не шагает по дну")
 expect(w.fatigue>2. and w.anim.current_animation==&"river/stroke","гребок, расход сил, рывок из воды заблокирован")
 expect(not w.request_dash(w.hero.position+Vector3.RIGHT*2),"из плавания нельзя ускориться наземным рывком")
 await shot("02 — Плавание")
 var other:=Vector2(middle+16.,z)
 click(w,other)
 for i in 630:
  await physics_frame
  if player_xz(w).distance_to(other)<.6:break
 expect(is_instance_valid(w) and not w.swimming and player_xz(w).distance_to(other)<.85,"с обычным запасом сил переплывает узкое русло и выходит на берег")
 var before_hp:float=w.hp
 var before_bag:Dictionary=w.bag.duplicate()
 click(w,Vector2(middle,z))
 for i in 480:
  await physics_frame
  if w.swimming:break
 expect(w.swimming,"с другого берега снова вошёл в воду")
 var actual_bank:Vector3=w.last_bank
 w.fatigue=99.0
 for i in 120:
  await physics_frame
  if current_scene!=w:break
 expect(current_scene!=w and current_scene.screen=="drowned","изнеможение считается смертью и открывает экран утопления")
 if current_scene==w:quit(1);return
 await shot("03 — Возвращение после гибели")
 current_scene.enter(false)
 await scene_changed
 w=current_scene
 for i in 15:await physics_frame
 print("RIVER resumed ",w.hero.position," expected ",actual_bank," deaths ",w.water_deaths," swimming ",w.swimming)
 expect(w.water_deaths==1 and not w.swimming and w.hero.position.distance_to(actual_bank)<1.9,"после «Продолжить» герой на последнем берегу, гибель учтена")
 expect(w.bag==before_bag and w.hp>0. and before_hp>0.,"вещи сохранены, герой жив")
 var cross:=Vector2(156.,w.terrain.rivers.BRIDGE)
 expect(w.terrain.water_depth(cross)==0.,"настил моста не включает плавание")
 print("RIVER_FAIL ",fails)
 quit(fails)
