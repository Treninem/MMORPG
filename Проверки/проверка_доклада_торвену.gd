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


func button(page:Node,text:String)->Button:
 if not is_instance_valid(page):return null
 for item in page.find_children("*","Button",true,false):
  if item is Button and item.text==text and item.visible:return item
 return null

func read_line(page:Node,needle:String)->String:
 if not is_instance_valid(page):return ""
 for item in page.find_children("*","Label",true,false):
  if needle in item.text:return item.text
 return ""

func put_knowledge(facts:Dictionary)->void:
 var c=cfg()
 c.set_value("session","act_two_story",facts)
 expect(c.save("user://test-ui.cfg")==OK,"изолированный сейв с фактическим набором знаний")

func open_torven(w)->void:
 expect(w.conversation_target()=="N02","ближайший фактически Торвен")
 await press_e()
 expect(w.panel.mode=="npc" and w.villagers.speaking=="N02","E открыл настоящее окно Торвена")
 var npc:Node3D=w.villagers.actors.N02.unit
 expect(heading(w.hero,npc)>.97 and heading(npc,w.hero)>.97,"развернулись лицом друг к другу")
 expect(not w.villagers.dialog_weapons.is_empty() and w.villagers.dialog_weapons.all(func(n):return not n.visible),"меч скрыт без сброса экипировки")

func layout_ok(w)->bool:
 var page=w.panel.window
 var river=button(page,"Находки за мостом")
 var barn=button(page,"Доложить о волках")
 var exit=button(page,"До встречи")
 if not river or not barn or not exit:return false
 var a=barn.get_global_rect()
 var b=river.get_global_rect()
 var c=exit.get_global_rect()
 var bar=page.get_global_rect()
 return bar.encloses(a) and bar.encloses(b) and bar.encloses(c) and not a.intersects(b) and not a.intersects(c) and not b.intersects(c)

func run():
 if "--test-ui" not in OS.get_cmdline_user_args():
  push_error("Проверка Торвена требует --test-ui и отдельный XDG_DATA_HOME.")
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
 m.entry.text="Торвен (проверка)"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 await physics_frames(8)
 var w=current_scene
 var talk=Vector2(51.5,-191)
 var start=Vector2(43.,-190.)
 var all={"version":1,"bridge_cargo_inspected":true,"river_boot_tracks_seen":true,"river_wagoner_heard":true}
 var baseline="--act-two-torven-baseline" in OS.get_cmdline_user_args()
 if graphical:
  write_fixture(true,Vector3(talk.x,.12,talk.y))
  put_knowledge(all)
  w=await load_continue()
  await open_torven(w)
  expect(is_instance_valid(button(w.panel.window,"Доложить о волках")),"старый доклад на месте")
  if not baseline:expect(layout_ok(w),"обе темы и выход полностью помещаются")
  await snap("01_Торвен_обычная")
  var c=Camera3D.new()
  w.add_child(c)
  w.cam.current=false
  c.current=true
  c.projection=Camera3D.PROJECTION_ORTHOGONAL
  c.size=14.
  c.position=Vector3(49.,10.,-186.)
  c.look_at(Vector3(52.,.9,-191.))
  await snap("02_Торвен_ближе")
  if not baseline:
   await click_text(w.panel.window,"Находки за мостом")
   expect(text_inside(w.panel.window,"Возчик жив."),"полный доклад помещается")
   await snap("03_Торвен_ответ")
  print("TORVEN_REPORT_AB_FAIL ",failures)
  quit(failures)
  return

 write_fixture(false,Vector3(talk.x,.12,talk.y))
 put_knowledge(all)
 w=await load_continue()
 expect(w.story.stage()=="M06","отрицательный тест старого Акта I")
 await open_torven(w)
 expect(button(w.panel.window,"Находки за мостом")==null,"до плиты нового доклада нет даже с необычным старым сейвом")
 expect(is_instance_valid(button(w.panel.window,"Доложить о волках")),"старый доклад по-прежнему доступен")
 await click_text(w.panel.window,"До встречи")

 write_fixture(true,Vector3(start.x,.1,start.y))
 w=await load_continue()
 await walk(w,[start,Vector2(47.7,-190.8),talk])
 await open_torven(w)
 expect(button(w.panel.window,"Находки за мостом")==null,"после плиты без наблюдений доклада нет")
 expect(not cfg().has_section_key("session","act_two_story"),"открытие не создаёт знания")
 await click_text(w.panel.window,"До встречи")

 write_fixture(true,Vector3(start.x,.1,start.y))
 var partial={"version":1,"bridge_cargo_inspected":true}
 put_knowledge(partial)
 w=await load_continue()
 await walk(w,[start,Vector2(47.7,-190.8),talk])
 await open_torven(w)
 expect(layout_ok(w),"обе независимые темы и кнопка закрытия помещаются")
 await click_text(w.panel.window,"Находки за мостом")
 var line=read_line(w.panel.window,"Ты: ")
 expect(line.contains("Груз на месте.") and not line.contains("Возчик") and not line.contains("Следы"),"частичный доклад называет только груз")
 expect(text_inside(w.panel.window,"Ты: "),"частичный текст помещается")
 partial["river_torven_reported"]=1
 expect(cfg().get_value("session","act_two_story",{})==partial,"зафиксирован только факт доклада о грузе")
 expect(not w.story.has_fact(&"barn_help_credited"),"доклад Акта II не помечает амбар")
 expect(is_instance_valid(button(w.panel.window,"Доложить о волках")),"выбор амбара не пропал")
 await click_text(w.panel.window,"Доложить о волках")
 expect(w.story.has_fact(&"barn_help_credited"),"отдельно записался старый доклад об амбаре")
 expect(cfg().get_value("session","act_two_story",{})==partial,"старый доклад не поменял сведения Акта II")
 var hidden:Array=w.villagers.dialog_weapons.duplicate()
 await click_text(w.panel.window,"До встречи")
 expect(w.panel.mode.is_empty() and hidden.all(func(n):return n.visible),"после закрытия оружие снова отображается")
 w=await load_continue()
 expect(w.east_cart.state==partial and w.story.has_fact(&"barn_help_credited"),"Continue сохраняет оба доклада независимо")
 await open_torven(w)
 expect(button(w.panel.window,"Находки за мостом")==null and button(w.panel.window,"Доложить о волках")==null,"старые сведения повторно не засчитываются")
 await click_text(w.panel.window,"До встречи")
 all["river_torven_reported"]=1
 put_knowledge(all)
 w=await load_continue()
 await open_torven(w)
 await click_text(w.panel.window,"Находки за мостом")
 line=read_line(w.panel.window,"Ты: ")
 expect(line.contains("Возчик жив.") and line.contains("Следы идут к реке.") and not line.contains("Груз на месте."),"добавление знаний докладывает только новые факты")
 all["river_torven_reported"]=7
 expect(cfg().get_value("session","act_two_story",{})==all,"сохранены все три наблюдения и все три отметки доклада")
 await click_text(w.panel.window,"До встречи")
 w=await load_continue()
 expect(w.east_cart.state==all and w.story.has_fact(&"barn_help_credited"),"Continue держит всю историю")
 var full=all.duplicate(true)
 full.erase("river_torven_reported")
 put_knowledge(full)
 w=await load_continue()
 await open_torven(w)
 var before_bag:Dictionary=w.bag.duplicate()
 var before_xp=w.xp
 var before_skill=w.skill_points
 await click_text(w.panel.window,"Находки за мостом")
 line=read_line(w.panel.window,"Ты: ")
 expect(line.contains("Груз на месте.") and line.contains("Следы идут к реке.") and line.contains("Возчик жив."),"полный доклад передаёт все три известных факта")
 expect(text_inside(w.panel.window,"Возчик жив."),"полный текст помещается")
 expect(w.bag==before_bag and w.xp==before_xp and w.skill_points==before_skill,"нет наград, опыта или сдвига навыков")
 print("ACT_TWO_TORVEN_REPORT_FAIL ",failures)
 quit(failures)
