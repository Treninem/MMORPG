extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("WATER_TIDE_TWO ", "OK " if b else "FAIL ",t)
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
 var args:=OS.get_cmdline_user_args()
 var resume:bool="--gui-continue" in args
 if "--test-ui" not in args or FileAccess.file_exists("user://test-ui.cfg")!=resume:
  quit(91);return
 var on:bool="--water-candidate" in args
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks()
 var m=current_scene
 if DisplayServer.get_name()!="headless":
  m.cfg.set_value("game","scale",.60)
  m.cfg.set_value("game","range",55)
  m.apply()
 if resume:
  var cfg:=ConfigFile.new()
  if not ok(cfg.load("user://test-ui.cfg")==OK and cfg.has_section_key("session","progress"),"сохранение создано первой графической фазой"):quit(98);return
  var saved_points:int=cfg.get_value("session","progress")[2]
  await verify_continue(m,saved_points)
  return
 await click(m,"Новая игра")
 m.choice_controls["class"].select(1)
 m.choice_controls["class"].item_selected.emit(1)
 m.entry.text="Прилив II: проверка"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 ok(not w.can_learn(122),"122 недоступен без предка")
 grow(12)
 key(KEY_TAB)
 await ticks()
 for id in [11,30,42,55,86]:await buy(id)
 ok(not w.can_learn(122),"86 не является новым ребром к 122")
 for id in [43,58]:await buy(id)
 ok(not w.can_learn(122),"58 не заменяет выбранный направленный предок 123")
 for id in [87,123]:await buy(id)
 ok(58 in w.Branches.NODE[122][1] and 123 in w.Branches.NODE[122][1] and 212 in w.Branches.NODE[272][1] and 213 in w.Branches.NODE[272][1],"старые рёбра 122/272 не перемещены")
 await card(122)
 await snap("01-card-122")
 ok(w.Branches.is_live(122)==on,"приёмка касается второго ранга Прилива")
 if not on:
  ok(not w.can_learn(122),"в базе 122 проектный")
  print("WATER_TIDE_TWO_FAIL ",failed)
  quit(failed)
  return
 w.level=11
 ok(not w.can_learn(122),"ниже уровня 12 не покупается")
 w.level=12
 ok(w.can_learn(122) and not w.Branches.is_live(272) and not w.Branches.is_live(125),"122 доступен; IV и Ледяное стекло остались проектом")
 await card(55)
 var slot:=seek(w.panel.skill_card,"5")
 if not ok(slot is Button and not slot.disabled,"доступна старая клавиша 5"):quit(93);return
 mouse(slot.get_global_rect().get_center())
 await ticks()
 ok(w.panel.assign[4]==10000 and w.panel.assign[0]==1,"тайминг и слоты воды/Пламени прежние")
 pose(Vector3(-48.,0.,-163.))
 await ticks(13)
 var a:=wolf()
 var b:=enemy(&"MOB-01-B")
 if not ok(a!=null and b!=null,"два настоящих волка"):quit(94);return
 await approach(a)
 var cost:float=w.water.cost(w)
 w.mp=40.
 var hp:float=a.get_meta("hp")
 cast_at(a)
 ok(near(w.mp,40.-cost+1.) and float(a.get_meta("hp"))<hp and near(w.water.movement_factor(a),.8),"I на реальном волке возвращает 1; скорость ×0,8")
 var slow_at:float=a.get_meta("water_slow_until")
 ok(near(slow_at-w.water.clock,1.5),"старое замедление длится ровно 1,5 с")
 key(KEY_TAB)
 await ticks()
 await card(122)
 var buy122:=seek(w.panel.skill_card,"За очко")
 if not ok(buy122 is Button and not buy122.disabled,"кнопка 122 доступна по связному 123"):quit(95);return
 var old:int=w.skill_points
 mouse(buy122.get_global_rect().get_center())
 var board:Control=w.panel.skill_board
 ok(w.learned_skill(122) and w.skill_points==old-1,"реальная покупка 122 снимает 1 очко")
 ok(board.fog_dissolve_id==122 and board.pulse_id==122 and near(board._tree_fog_strength(122,true),0.),"прежнее рассеивание тумана и свет")
 await ticks(8)
 await snap("02-purchase-mist-122")
 await ticks(50)
 await snap("03-learned-122")
 key(KEY_TAB)
 await ticks(366)
 await approach(a)
 ok(not wet(a),"старое замедление исчезло")
 var old_refund:float=w.water.refund_ready_at
 w.mp=cost-.1
 cast_at(a)
 ok(near(w.mp,cost-.1) and near(w.water.refund_ready_at,old_refund),"нет маны: нет попытки и нет возврата")
 var miss_seed:=-1
 for n in 600:
  seed(n)
  if randf()>.97:
   miss_seed=n
   break
 hp=a.get_meta("hp")
 w.mp=40.
 cast_at(a,miss_seed)
 ok(near(w.mp,40.-cost) and near(float(a.get_meta("hp")),hp) and not wet(a) and near(w.water.refund_ready_at,old_refund),"промах стоит цену и не даёт ни возврата, ни замедления")
 await ticks(170)
 await approach(a)
 hp=a.get_meta("hp")
 w.mp=40.
 cast_at(a)
 var ready:float=w.water.refund_ready_at
 ok(near(w.mp,40.-cost+2.) and float(a.get_meta("hp"))<hp and near(w.water.movement_factor(a),.8),"II на настоящем волке с I возвращает ровно 2; замедление остаётся 20%")
 ok(near(ready-w.water.clock,6.) and near(float(a.get_meta("water_slow_until"))-w.water.clock,1.5),"общий откат 6 с; длительность замедления остаётся 1,5 с")
 cast_at(a)
 ok(near(w.mp,40.-cost+2.) and near(w.water.refund_ready_at,ready),"повтор на откате самого каста ничего не тратит")
 await ticks(170)
 await approach(b)
 w.mp=40.
 hp=b.get_meta("hp")
 cast_at(b)
 ok(w.water.clock<ready and float(b.get_meta("hp"))<hp and near(w.mp,40.-cost) and near(w.water.refund_ready_at,ready),"до 6 с другой волк не возвращает ману")
 await ticks(205)
 await approach(a)
 a.set_meta("hp",float(a.get_meta("max_hp")))
 w.mp=40.
 key(KEY_1)
 seed(1235)
 mouse(w.cam.unproject_position(a.position))
 ok(near(w.mp,40.-10.*(1.-w.branch_bonus("spell_saving"))) and near(w.water.refund_ready_at,ready) and not wet(a),"обычное Пламя не запускает Прилив и не замедляет")
 await ticks(8)
 if not is_instance_valid(a) or a.is_queued_for_deletion():a=b
 if not ok(is_instance_valid(a) and not a.is_queued_for_deletion(),"после контрольного Пламени есть живая цель"):quit(97);return
 await approach(a)
 a.set_meta("hp",float(a.get_meta("max_hp")))
 w.mp=40.
 cast_at(a)
 ok(w.water.clock>ready and near(w.mp,40.-cost+2.) and near(w.water.refund_ready_at-w.water.clock,6.),"после 6 с вода снова возвращает 2")
 var points:int=w.skill_points
 m=await return_menu()
 var cfg:=ConfigFile.new()
 ok(cfg.load("user://test-ui.cfg")==OK and cfg.has_section_key("session","progress"),"штатный выход создал сохранение")
 ok(not FileAccess.get_file_as_string("user://test-ui.cfg").contains("refund_ready_at"),"сеансовый откат не записывается")
 if "--gui-stage" in args:
  print("WATER_TIDE_TWO_GUI_STAGE_FAIL ",failed)
  quit(failed)
  return
 await verify_continue(m,points)
func verify_continue(m,points:int):
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 ok(w.learned_skill(86) and w.learned_skill(122) and w.skill_points==points and w.panel.assign[4]==10000 and w.panel.assign[0]==1 and near(w.water.refund_ready_at,0.),"Continue хранит ранги и слоты; откат не переносится")
 pose(Vector3(-166.9,0,-242.3))
 await ticks(8)
 key(KEY_E)
 await ticks(16)
 w=current_scene
 if not ok(w.crypt and w.terrain.get_node_or_null("Склеп/Босс")!=null,"E открывает настоящий склеп"):quit(96);return
 var cost:float=w.water.cost(w)
 var boss:Node3D=w.terrain.get_node("Склеп/Босс")
 pose(boss.position+Vector3(0.,0.,1.4))
 await ticks(8)
 w.mp=w.max_mp()
 var max_before:float=w.mp
 var hp:float=boss.get_meta("hp")
 cast_at(boss)
 ok(float(boss.get_meta("hp"))<hp and near(w.mp,max_before-cost+2.) and w.mp<=w.max_mp() and not wet(boss),"на реальном боссе засчитывается +2 за урон без замедления")
 print("WATER_TIDE_TWO_FAIL ",failed)
 quit(failed)
