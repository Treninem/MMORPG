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


func walk(w,coords:Array)->void:
 for i in range(1,coords.size()):
  expect(await track(w,[coords[i-1],coords[i]]),"штатный ПКМ %s → %s" % [coords[i-1],coords[i]])
 await physics_frames(6)

func check_clue(w,track_first:bool,exp:Dictionary)->void:
 var find_text="Осмотреть следы" if track_first else "Осмотреть телегу"
 var outcome="Следы пошли к реке" if track_first else "Груз на месте"
 var key="river_boot_tracks_seen" if track_first else "bridge_cargo_inspected"
 expect(find_text in w.hud.text,"реальное приглашение E: "+find_text)
 await press_e()
 expect(outcome in w.hud.text,"реальное сообщение: "+outcome)
 exp[key]=true
 expect(cfg().get_value("session","act_two_story",{})==exp,"сохранён точный набор улик")
 var original=FileAccess.get_file_as_string("user://test-ui.cfg")
 await press_e()
 expect(FileAccess.get_file_as_string("user://test-ui.cfg")==original,"повторное E не меняет сейв")


func click_text(page:Node,text:String)->void:
 var found:Button=null
 for item in page.find_children("*","Button",true,false):
  if item is Button and item.text==text and item.visible:found=item;break
 expect(is_instance_valid(found),"штатная кнопка "+text)
 if not found:return
 var pos=found.get_global_transform_with_canvas()* (found.size*.5)
 for down in [true,false]:
  var event=InputEventMouseButton.new()
  event.position=pos
  event.global_position=pos
  event.button_index=MOUSE_BUTTON_LEFT
  event.pressed=down
  root.push_input(event,true)
 await physics_frames(6)

func text_inside(page:Node,text:String)->bool:
 for item in page.find_children("*","Label",true,false):
  if text in item.text:
   return item.get_line_height()*item.get_line_count()<=item.size.y+.01
 return false

func heading(a:Node3D,b:Node3D)->float:
 var d=b.global_position-a.global_position
 d.y=0.
 var visual=a.global_basis.z
 visual.y=0.
 return d.normalized().dot(visual.normalized())

func open_dialog(w)->void:
 expect("Поговорить с возчиком" in w.hud.text,"реальное приглашение E")
 await press_e()
 expect(w.panel.mode=="wagoner","E открывает разговор с возчиком")
 expect(text_inside(w.panel.window,"Возчик"),"заголовок в пределах")
 expect(heading(w.hero,w.east_cart.wagoner.actor)>.97 and heading(w.east_cart.wagoner.actor,w.hero)>.97,"лицом друг к другу, проверка поворота")
 expect(w.hero.global_position.distance_to(w.east_cart.wagoner.actor.global_position)>1.3,"герой не упирается в тело")
 expect(w.weapon.visible,"экипировка остаётся активной")
 var hidden:Array=w.east_cart.wagoner.dialogue_weapons
 expect(not hidden.is_empty() and hidden.all(func(node):return not node.visible),"видимый меч убран только на время разговора")

func talk_wagoner(w,asked:String,before:Dictionary)->void:
 await open_dialog(w)
 expect(cfg().get_value("session","act_two_story",{})==before,"одно приветствие не записывает свидетельство")
 expect(text_inside(w.panel.window,"Сапог"),"приветствие в границах окна")
 await click_text(w.panel.window,asked)
 expect(text_inside(w.panel.window,"Дорогу размыло"),"реплика в границах окна")
 var next=before.duplicate(true)
 next["version"]=1
 next["river_wagoner_heard"]=true
 expect(cfg().get_value("session","act_two_story",{})==next,"новое свидетельство не заменяет две улики")
 var hidden:Array=w.east_cart.wagoner.dialogue_weapons.duplicate()
 await click_text(w.panel.window,"До встречи")
 expect(w.panel.mode.is_empty() and hidden.all(func(node):return node.visible),"после закрытия оружие снова видно")

func run():
 if "--test-ui" not in OS.get_cmdline_user_args():
  push_error("Проверка разговора требует --test-ui и отдельный XDG_DATA_HOME.")
  quit(2)
  return
 var xdg=OS.get_environment("XDG_DATA_HOME")
 if xdg.is_empty() or not xdg.is_absolute_path() or DirAccess.open(xdg)==null or FileAccess.file_exists("user://test-ui.cfg") or FileAccess.file_exists("user://options.cfg"):
  push_error("Отдельный абсолютный XDG_DATA_HOME должен существовать и не содержать игровой профиль.")
  quit(2)
  return
 graphical=DisplayServer.get_name()!="headless"
 var m=await main()
 m.create()
 m.entry.text="Возчик у берега (проверка)"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 await physics_frames(8)
 var w=current_scene
 var talk=Vector2(171.18,-130.88)
 var near_tracks=Vector2(175.23,-130.43)
 var near_cart=Vector2(189.65,-125.)
 var mid=Vector2(184.,-128.)
 if graphical:
  write_fixture(true,Vector3(talk.x,2.,talk.y))
  w=await load_continue()
  await physics_frames(10)
  await snap("01_штатная")
  var c=Camera3D.new()
  w.add_child(c)
  w.cam.current=false
  c.current=true
  c.projection=Camera3D.PROJECTION_ORTHOGONAL
  c.size=13.
  c.position=Vector3(170.5,17.,-132.)
  c.look_at(Vector3(170.47,1.8,-132.1))
  await snap("02_сверху")
  c.position=Vector3(161.,9.2,-130.)
  c.look_at(Vector3(170.,1.95,-131.9))
  await snap("03_с_реки")
  c.position=Vector3(178.,10.,-130.6)
  c.look_at(Vector3(170.,1.95,-131.9))
  await snap("04_от_телеги")
  if not "--act-two-wagoner-baseline" in OS.get_cmdline_user_args():
   w.cam.current=true
   await open_dialog(w)
   await snap("05_разговор")
   await click_text(w.panel.window,"Что случилось?")
   expect(text_inside(w.panel.window,"Дорогу размыло"),"реальная читаемая реплика")
   await snap("06_рассказ")
  print("WAGONER_AB_FAIL ",failures)
  quit(failures)
  return
 var legacy="--legacy-two-clues" in OS.get_cmdline_user_args()
 write_fixture(false,Vector3(talk.x,2.,talk.y))
 w=await load_continue()
 expect(w.story.stage()=="M06" and not is_instance_valid(w.east_cart.wagoner.actor),"до чтения плиты возчик не появляется")
 await press_e()
 expect(not cfg().has_section_key("session","act_two_story"),"до плиты E не создаёт факт")
 write_fixture(true,Vector3(136.,.7,-124.))
 var expected={}
 if legacy:
  var c=cfg()
  expected={"version":1,"bridge_cargo_inspected":true,"river_boot_tracks_seen":true}
  c.set_value("session","act_two_story",expected)
  expect(c.save("user://test-ui.cfg")==OK,"прежний формат версии 1 с обеими уликами")
 w=await load_continue()
 expect(w.story.stage()=="ACT_I_DONE" and is_instance_valid(w.east_cart.wagoner.actor),"возчик на месте после Акта I")
 expect(not w.story.has_fact(w.story.BARN_REPORTED),"разговор с Торвеном не нужен")
 var old_bag:Dictionary=w.bag.duplicate()
 var old_xp=w.xp
 var old_skill=w.skill_points
 await walk(w,[Vector2(136,-124),Vector2(174,-124),talk])
 await talk_wagoner(w,"Что случилось с телегой?" if legacy else "Что случилось?",expected)
 expected["version"]=1
 expected["river_wagoner_heard"]=true
 w=await load_continue()
 expect(w.east_cart.state==expected,"Continue сохранил свидетельство отдельно")
 var binary=FileAccess.get_file_as_string("user://test-ui.cfg")
 await open_dialog(w)
 expect(text_inside(w.panel.window,"Дорогу размыло"),"повтор даёт услышанное, без новой записи")
 await click_text(w.panel.window,"До встречи")
 expect(FileAccess.get_file_as_string("user://test-ui.cfg")==binary,"повторное E не меняет сейв")
 if not legacy:
  await walk(w,[talk,near_tracks])
  await check_clue(w,true,expected)
  await walk(w,[near_tracks,mid,near_cart])
  await check_clue(w,false,expected)
 w=await load_continue()
 expect(w.east_cart.state=={"version":1,"bridge_cargo_inspected":true,"river_boot_tracks_seen":true,"river_wagoner_heard":true},"загрузка сохраняет все три разных факта")
 expect(w.bag==old_bag and w.xp==old_xp and w.skill_points==old_skill,"нет предметов, опыта и очков")
 print("ACT_TWO_WAGONER_FAIL ",failures)
 quit(failures)
