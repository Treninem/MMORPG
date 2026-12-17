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
 var prefix=OS.get_environment("CART_PREFIX")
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
 var mouse=InputEventMouseButton.new()
 mouse.position=pos
 mouse.global_position=pos
 mouse.button_index=MOUSE_BUTTON_RIGHT
 mouse.pressed=true
 root.push_input(mouse,true)
func zap(w,x:float,z:float)->Dictionary:
 var state=w.get_world_3d().direct_space_state
 return state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,25,z),Vector3(x,-18,z),1,[w.hero.get_rid()]))
func reach(w,to:Vector2)->bool:
 await physics_frames(6)
 w.follow()
 var h=zap(w,to.x,to.y)
 if h.is_empty():return false
 right_click(w,h.position)
 print("CLICK_GOAL ",to," hit ",h.position," real ",w.panel.destination," hero ",w.hero.position," path ",w.path)
 for f in 164:
  await physics_frame
  if Vector2(w.hero.position.x,w.hero.position.z).distance_to(to)<1.62 and w.path.is_empty(): return true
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

func cfg()->ConfigFile:
 var c=ConfigFile.new()
 expect(c.load("user://test-ui.cfg")==OK,"разбор изолированного сейва")
 return c

func write_fixture(after_tablet:bool, at:Vector3)->void:
 var c=cfg()
 var f={"version":1,"prologue_done":true,"intro_shadow_repulsed":true,"gate_seen":true,"safe_rest_known":true,"barn_threat_resolved":true,"first_craft_done":true,"crypt_seen":true,"m05_entry_resolved":true,"crypt_entered":true,"boss_defeated":true}
 if after_tablet:f["lore_previous_confirmed"]=true
 c.set_value("session","act_one_story",f)
 c.set_value("session","checkpoint",at)
 c.set_value("session","villager_clock",600.)
 if c.has_section_key("session","act_two_story"):c.erase_section_key("session","act_two_story")
 expect(c.save("user://test-ui.cfg")==OK,"установлена фикстура финала первого акта")

func load_continue():
 var m=await main()
 m.start()
 var selected:Button=null
 for child in m.box.get_children():
  if child is Button and child.text=="Продолжить":selected=child
 expect(is_instance_valid(selected),"кнопка Продолжить найдена на штатном экране")
 if not is_instance_valid(selected):
  quit(1)
  return null
 selected.pressed.emit()
 await scene_changed
 await physics_frames(12)
 return current_scene

func press_e():
 var event=InputEventKey.new()
 event.physical_keycode=KEY_E
 event.pressed=true
 root.push_input(event,true)
 await physics_frames(4)

func run():
 if "--test-ui" not in OS.get_cmdline_user_args():
  push_error("Проверка улики требует --test-ui и отдельный XDG_DATA_HOME.")
  quit(2)
  return
 var xdg=OS.get_environment("XDG_DATA_HOME")
 if xdg.is_empty() or not xdg.is_absolute_path() or DirAccess.open(xdg)==null or FileAccess.file_exists("user://test-ui.cfg") or FileAccess.file_exists("user://options.cfg"):
  push_error("Задайте XDG_DATA_HOME в абсолютный отдельный каталог без существующего профиля.")
  quit(2)
  return
 graphical=DisplayServer.get_name()!="headless"
 var m=await main()
 m.create()
 m.entry.text="Улика за мостом (тест)"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 await physics_frames(8)
 var w=current_scene
 if graphical:
  write_fixture(true,Vector3(189.65,3.45,-125.))
  w=await load_continue()
  await physics_frames(10)
  if "--act-two-cart-hud-only" in OS.get_cmdline_user_args():
   expect(w.east_cart.near() and "Осмотреть телегу" in w.hud.text,"GUI E-приглашение")
   await press_e()
   expect("Груз на месте" in w.hud.text,"GUI результат после E")
   await snap("05_груз_на_месте")
   print("CART_GUI_E_FAIL ",failures)
   quit(failures)
   return
  await snap("01_штатная")
  var c=Camera3D.new()
  w.add_child(c)
  w.cam.current=false
  c.current=true
  c.projection=Camera3D.PROJECTION_ORTHOGONAL
  c.size=25.
  c.position=Vector3(192.,22.,-125.96)
  c.look_at(Vector3(192.,3.13,-126.))
  await snap("02_сверху")
  c.size=21.
  c.position=Vector3(179.,13.,-122.)
  c.look_at(Vector3(191.,3.,-123.))
  await snap("03_с_моста")
  c.position=Vector3(204.,13.,-128.)
  c.look_at(Vector3(190.,3.,-123.))
  await snap("04_с_поворота")
  print("CART_AB_FAIL ",failures)
  quit(failures)
  return

 write_fixture(false,Vector3(189.65,3.45,-125.))
 w=await load_continue()
 expect(w.story.stage()=="M06" and not is_instance_valid(w.east_cart.cart),"сейв до плиты не создаёт телегу")
 await press_e()
 expect(not cfg().has_section_key("session","act_two_story"),"E в точке до плиты ничего не создаёт")
 write_fixture(true,Vector3(136.,.7,-124.))
 w=await load_continue()
 expect(w.story.stage()=="ACT_I_DONE" and is_instance_valid(w.east_cart.cart),"сейв после плиты открывает улику")
 expect(not w.story.has_fact(w.story.BARN_REPORTED),"не требуется доклад Торвену")
 var points=[Vector2(136,-124),Vector2(174,-124),Vector2(183,-121.4),Vector2(189.65,-125.)]
 for i in range(1,points.size()):
  expect(await track(w,[points[i-1],points[i]]),"штатное ПКМ %s → %s"%[points[i-1],points[i]])
 var center:Vector3=w.east_cart.cart.to_global(Vector3(0.,0.,-1.34))
 var wheel_hit=zap(w,center.x,center.z)
 expect(not wheel_hit.is_empty() and wheel_hit.collider.get_parent()==w.east_cart.cart,"у кузова физическая коллизия")
 expect(not w.clear_segment(Vector2(w.hero.position.x,w.hero.position.z),Vector2(center.x,center.z)),"навигация не проходит сквозь кузов")
 expect(w.east_cart.near(),"точка возле телеги в зоне осмотра")
 expect("Осмотреть телегу" in w.hud.text,"реальное уведомление E на HUD")
 var before:Dictionary=w.bag.duplicate()
 var xp=w.xp
 var local=ProjectSettings.globalize_path("user://test-ui.cfg")
 var dir=DirAccess.open(local.get_base_dir())
 expect(dir.rename("test-ui.cfg","fail-fixture.cfg")==OK,"имитирован отказ записи (нет файла test-ui)")
 await press_e()
 expect(w.east_cart.state.is_empty() and not has_meta(w.east_cart.SAVE_KEY),"неудачное сохранение откатывает факт и метаданные")
 expect("Не удалось сохранить" in w.hud.text,"отказ сообщает конкретную причину, а не успех")
 expect(dir.rename("fail-fixture.cfg","test-ui.cfg")==OK,"файл тестового профиля восстановлен")
 await press_e()
 var after=cfg()
 expect(after.get_value("session","act_two_story",{})=={"version":1,"bridge_cargo_inspected":true},"E зафиксировал именно один факт на диске")
 expect("Груз на месте" in w.hud.text,"результат выводится в игре")
 expect(w.bag==before and w.xp==xp,"предметы, опыт и награды не менялись")
 var raw=FileAccess.get_file_as_string("user://test-ui.cfg")
 await press_e()
 expect(FileAccess.get_file_as_string("user://test-ui.cfg")==raw,"повторное E не меняет сейв")
 w=await load_continue()
 expect(w.east_cart.state=={"version":1,"bridge_cargo_inspected":true},"Continue восстановил факт")
 expect(w.east_cart.near() and "Груз на месте" in w.hud.text,"Continue вернул героя у телеги и не просит повторного осмотра")
 expect(w.bag==before and w.xp==xp,"после Continue награда не добавлена")
 print("ACT_TWO_CART_FAIL ",failures)
 quit(failures)
