extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("WATER_TIDE ", "OK " if b else "FAIL ",t)
 if not b:failed+=1
 return b
func ticks(n:=2):
 for i in n:await physics_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless":return
 var p:=OS.get_environment("PROBE_SHOTS")
 if p.is_empty():return
 RenderingServer.force_draw()
 var image:=root.get_texture().get_image()
 ok(image.get_size()==Vector2i(1280,720) and image.save_png(p.path_join(name+".png"))==OK,"кадр 1280×720 "+name)
func key(code:int):
 for pressed in [true,false]:
  var e:=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=pressed
  root.push_input(e,true)
func mouse(p:Vector2,button:=MOUSE_BUTTON_LEFT):
 for pressed in [true,false]:
  var e:=InputEventMouseButton.new()
  e.pressed=pressed
  e.position=p
  e.global_position=p
  e.button_index=button
  root.push_input(e,true)
func seek(n:Node,title:String)->Control:
 for c in n.get_children():
  if (c is Button or c is Label) and c.text==title:return c
  var x:=seek(c,title)
  if x!=null:return x
 return null
func click(n:Node,t:String):
 var c:=seek(n,t)
 if ok(c!=null,"UI "+t):mouse(c.get_global_rect().get_center())
 await ticks()
func card(id:int):
 var board:Control=w.panel.skill_board
 board.focus_node(id,false)
 await ticks()
 mouse(board.get_global_transform() * board.pos(id))
 await ticks()
 ok(w.panel.selected==id,"реальная карточка "+str(id))
func buy(id:int):
 await card(id)
 var old:int=w.skill_points
 var b:=seek(w.panel,"За очко")
 if not ok(b is Button and not b.disabled,"легальная кнопка покупки "+str(id)):return
 mouse(b.get_global_rect().get_center())
 await ticks()
 ok(w.learned_skill(id) and w.skill_points==old-1,"реальная покупка за 1 очко "+str(id))
func near(a:float,b:float)->bool:return absf(a-b)<.00015
func grow(lv:int):
 while w.level<lv:w.earn(w.next_xp())
func wolf()->Node3D:
 for mob in w.enemies:
  if is_instance_valid(mob) and mob.get_meta("encounter_id","")==&"MOB-01-A":return mob
 return null
func pose(pos:Vector3):
 w.hero.position=w.story.ground(pos)+Vector3.UP*.02
 w.hero.velocity=Vector3.ZERO
 w.path.clear()
 w.target=null
 w.chase=false
func enemy(id:StringName)->Node3D:
 for mob in w.enemies:
  if is_instance_valid(mob) and mob.get_meta("encounter_id","")==id:return mob
 return null
func put_at(n:Node3D,pos:Vector3):
 n.position=w.story.ground(pos)
func wet(mark:Node3D)->bool:return w.water.movement_factor(mark)<1.
func aim_water():
 key(KEY_5)
func cast_at(mark:Node3D,seed_value:int=1235):
 w.follow()
 var p:Vector2=w.cam.unproject_position(mark.position)
 aim_water()
 seed(seed_value)
 mouse(p)
func return_menu():
 key(KEY_ESCAPE)
 await ticks()
 await click(w,"В главное меню")
 await click(w,"Да")
 await ticks(12)
 return current_scene
func approach(mark:Node3D):
 pose(mark.position+Vector3(0.,0.,4.))
 mark.set_meta("timer",999.)
 await ticks(5)
 w.follow()
func run():
 if "--test-ui" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://test-ui.cfg"):
  quit(91);return
 var on:bool="--water-candidate" in OS.get_cmdline_user_args()
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks()
 var m=current_scene
 if DisplayServer.get_name()!="headless":
  m.cfg.set_value("game","scale",.60)
  m.cfg.set_value("game","range",55)
  m.apply()
 await click(m,"Новая игра")
 m.choice_controls["class"].select(1)
 m.choice_controls["class"].item_selected.emit(1)
 m.entry.text="Прилив: проверка"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 ok(not w.can_learn(86),"без 55 нельзя купить даже при наличии очков")
 while w.level<10:w.earn(w.next_xp())
 key(KEY_TAB)
 await ticks()
 for id in [11,30,42,55]:await buy(id)
 await card(86)
 await snap("01-card-86")
 ok(w.Branches.is_live(86)==on,"приёмка касается первого ранга 86")
 if not on:
  ok(not w.can_learn(86),"прежняя версия оставляет 86 проектом")
  print("WATER_TIDE_FAIL ",failed)
  quit(failed)
  return
 w.level=7
 ok(not w.can_learn(86),"нельзя купить ниже уровня 8 несмотря на 55")
 w.level=10
 await card(55)
 var slot:=seek(w.panel.skill_card,"5")
 if not ok(slot is Button and not slot.disabled,"доступна штатная клавиша 5"):quit(93);return
 mouse(slot.get_global_rect().get_center())
 await ticks()
 ok(w.panel.assign[4]==10000 and w.panel.assign[0]==1,"вода назначается, Пламя не заменено")
 pose(Vector3(-48.,0.,-163.))
 await ticks(13)
 var a:=wolf()
 var b:=enemy(&"MOB-01-B")
 if not ok(a!=null and b!=null,"два настоящих волка"):quit(94);return
 await approach(a)
 w.mp=40.
 var hp:float=a.get_meta("hp")
 cast_at(a)
 ok(near(w.mp,32.) and float(a.get_meta("hp"))<hp and wet(a),"без 86 реальное попадание стоит 8 маны")
 key(KEY_TAB)
 await ticks()
 await card(86)
 var buy86:=seek(w.panel.skill_card,"За очко")
 if not ok(buy86 is Button and not buy86.disabled,"кнопка 86 доступна по связному 55"):quit(95);return
 var old:int=w.skill_points
 mouse(buy86.get_global_rect().get_center())
 var board:Control=w.panel.skill_board
 ok(w.learned_skill(86) and w.skill_points==old-1,"реальная покупка 86 расходует 1 очко")
 ok(board.fog_dissolve_id==86 and board.pulse_id==86 and near(board._tree_fog_strength(86,true),0.),"покупка запускает прежнее рассеивание тумана и свет")
 await ticks(8)
 await snap("02-purchase-mist-86")
 await ticks(50)
 await snap("03-learned-86")
 ok(not w.learned_skill(122) and not w.learned_skill(272),"соседние ранги не приобретаются сами")
 key(KEY_TAB)
 await ticks(172)
 await approach(a)
 ok(not wet(a),"исходное замедление уже закончилось")
 w.mp=7.
 cast_at(a)
 ok(near(w.mp,7.) and w.water.refund_ready_at<=0.,"нет маны: нет попытки и нет возврата")
 var miss_seed:=-1
 for n in 600:
  seed(n)
  if randf()>.97:
   miss_seed=n
   break
 hp=a.get_meta("hp")
 w.mp=40.
 cast_at(a,miss_seed)
 ok(near(w.mp,32.) and near(float(a.get_meta("hp")),hp) and not wet(a) and w.water.refund_ready_at<=0.,"боевой промах списывает 8, не возвращает ману и не запускает откат Прилива")
 await ticks(170)
 await approach(a)
 hp=a.get_meta("hp")
 w.mp=40.
 cast_at(a)
 var ready:float=w.water.refund_ready_at
 var first_time:float=w.water.clock
 ok(near(w.mp,33.) and float(a.get_meta("hp"))<hp and wet(a),"первое настоящее попадание возвращает ровно 1 (чистая цена 7)")
 ok(near(ready-first_time,6.),"общий откат Прилива ровно 6 с")
 cast_at(a)
 ok(near(w.mp,33.) and near(w.water.refund_ready_at,ready),"повтор во время отката самого каста ничего не тратит")
 await ticks(170)
 await approach(b)
 w.mp=40.
 hp=b.get_meta("hp")
 cast_at(b)
 ok(w.water.clock<ready and float(b.get_meta("hp"))<hp and near(w.mp,32.) and near(w.water.refund_ready_at,ready),"до 6 с настоящее попадание по другой цели не возвращает ману")
 await ticks(205)
 await approach(a)
 a.set_meta("hp",float(a.get_meta("max_hp")))
 w.mp=40.
 key(KEY_1)
 seed(1235)
 mouse(w.cam.unproject_position(a.position))
 ok(near(w.mp,30.) and near(w.water.refund_ready_at,ready) and not wet(a),"попадание Пламени не запускает ожидающий Прилив")
 await ticks(8)
 # The separate Flame control may legitimately kill this wolf. Never dereference a freed target.
 if not is_instance_valid(a) or a.is_queued_for_deletion():a=b
 if not ok(is_instance_valid(a) and not a.is_queued_for_deletion(),"после контрольного Пламени есть живая цель"):quit(97);return
 await approach(a)
 a.set_meta("hp",float(a.get_meta("max_hp")))
 w.mp=40.
 cast_at(a)
 ok(w.water.clock>ready and near(w.mp,33.) and near(w.water.refund_ready_at-w.water.clock,6.),"после 6 с реальное водное попадание снова возвращает 1")
 var points:int=w.skill_points
 m=await return_menu()
 var cfg:=ConfigFile.new()
 cfg.load("user://test-ui.cfg")
 ok(not FileAccess.get_file_as_string("user://test-ui.cfg").contains("refund_ready_at"),"сеансовый откат не записывается")
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 ok(w.learned_skill(86) and w.skill_points==points and w.panel.assign[4]==10000 and near(w.water.refund_ready_at,0.),"Continue хранит узел, цену и слот; временный откат не переносится")
 pose(Vector3(-166.9,0,-242.3))
 await ticks(8)
 key(KEY_E)
 await ticks(16)
 w=current_scene
 if not ok(w.crypt and w.terrain.get_node_or_null("Склеп/Босс")!=null,"штатный переход к настоящему боссу"):quit(96);return
 var boss:Node3D=w.terrain.get_node("Склеп/Босс")
 pose(boss.position+Vector3(0.,0.,1.4))
 await ticks(8)
 w.mp=w.max_mp()
 var max_before:float=w.mp
 hp=boss.get_meta("hp")
 cast_at(boss)
 ok(float(boss.get_meta("hp"))<hp and near(w.mp,max_before-7.) and w.mp<=w.max_mp() and not wet(boss),"на реальном боссе урон засчитан для +1, но замедления нет и мана не переполняется")
 print("WATER_TIDE_FAIL ",failed)
 quit(failed)
