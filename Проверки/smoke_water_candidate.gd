extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("WATER_CANDIDATE ", "OK " if b else "FAIL ",t)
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
func run():
 var legacy:bool="--legacy-continue" in OS.get_cmdline_user_args()
 if "--test-ui" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://test-ui.cfg")!=legacy:
  quit(91);return
 var on:bool="--water-candidate" in OS.get_cmdline_user_args()
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks()
 var m=current_scene
 if legacy:
  var olds:=ConfigFile.new()
  olds.load("user://test-ui.cfg")
  var old_slots:Array=olds.get_value("session","progress",[])[5]
  await click(m,"Играть")
  await click(m,"Продолжить")
  await ticks(12)
  w=current_scene
  ok(w.tree_route().has(55) and w.water.available(w),"настоящий старый CFG с 55 даёт право, а не назначение")
  ok(w.panel.assign==old_slots and 10000 not in w.panel.assign and w.panel.assign.size()==6,"старые шесть назначений совпали целиком")
  key(KEY_5)
  ok(not w.panel.aim,"воды на старой пустой клавише нет")
  print("WATER_CANDIDATE_FAIL ",failed)
  quit(failed)
  return
 # Keep 1280×720 output while using the supported low 3D render scale for this GPU-light QA scene.
 if "--field-shots" in OS.get_cmdline_user_args():
  m.cfg.set_value("game","scale",.60)
  m.cfg.set_value("game","range",55)
  m.apply()
 await click(m,"Новая игра")
 m.choice_controls["class"].select(1)
 m.choice_controls["class"].item_selected.emit(1)
 m.entry.text="Вода: внутренняя проба"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 var starter:Array=w.panel.assign.duplicate()
 ok(starter[0]==1 and starter[4]<0 and starter.size()==6,"Пламя на прежней кнопке; пятая из шести пуста")
 aim_water()
 ok(not w.panel.aim,"без 55 нет водного наведения")
 if on:ok(not w.can_assign_skill(10000),"ранний кандидат запрещает чужой активный ID")
 while w.level<10:w.earn(w.next_xp())
 key(KEY_TAB)
 await ticks()
 for id in [11,30,42]:await buy(id)
 await card(55)
 await snap("01-water-before")
 var max_before:float=w.max_mp()
 await buy(55)
 ok(w.tree_route().has(55) and near(w.max_mp()-max_before,5.),"старый путь 55 и +5 к максимальной мане сохранены")
 ok(w.panel.assign==starter,"покупка 55 не меняет ни одного назначения")
 await snap("02-water-learned")
 await card(86)
 ok(not w.Branches.is_live(86) and not w.can_learn(86) and w.Branches.LIVE_COUNT==100,"узел 86 проектный, счётчик прежний")
 await cost_slot_path(starter,on)
 if not on:
  if "--legacy-save" in OS.get_cmdline_user_args():await return_menu()
  print("WATER_CANDIDATE_FAIL ",failed)
  quit(failed)
  return
 ok(w.panel.decimal_ru(2.75,2)=="2,75" and w.panel.decimal_ru(1.5,1)=="1,5","в карточке десятичные запятые")
 pose(Vector3(-48.,0.,-163.))
 await ticks(12)
 var a:=wolf()
 var b:=enemy(&"MOB-01-B")
 if not ok(a!=null and b!=null,"два реальных волка Волчьей кромки"):quit(93);return
 # Move only the test wolf to a nearby open patch for the Flame/Water visual comparison.
 var setup:Vector3=w.story.ground(Vector3(-33.,0.,-155.85))
 a.set_meta("home",setup)
 put_at(a,setup)
 pose(setup+Vector3(4.7,0.,.78))
 a.set_meta("timer",999.)
 b.set_meta("timer",999.)
 await ticks(2)
 put_at(a,setup)
 var before:Vector3=a.position
 await ticks(12)
 var normal:=Vector2(a.position.x-before.x,a.position.z-before.z).length()
 put_at(a,setup)
 before=a.position
 w.mp=40.
 var hp:float=a.get_meta("hp")
 w.follow()
 var fixed_camera:Transform3D=w.cam.global_transform
 var fixed_zoom:float=w.cam.size
 # Preserve one camera/position between the two shared-cast poses.
 if "--field-shots" in OS.get_cmdline_user_args():w.cam.size=12.
 key(KEY_1)
 seed(1235)
 mouse(w.cam.unproject_position(a.position))
 ok(float(a.get_meta("hp"))<hp and w.get_node_or_null("ВодныйОтклик")==null,"то же попадание Пламени не рисует водный круг")
 await ticks(4)
 if "--field-shots" in OS.get_cmdline_user_args():
  w.cam.global_transform=fixed_camera
  await snap("04-flame-same-camera")
 a.set_meta("hp",hp)
 put_at(a,setup)
 before=a.position
 w.mp=40.
 w.follow()
 aim_water()
 ok(w.panel.aim and w.panel.aim_id==w.Water.ID and near(w.mp,40.),"выбранная 5 только наводит без расхода маны")
 seed(1235)
 mouse(w.cam.unproject_position(a.position))
 ok(near(w.mp,32.) and float(a.get_meta("hp"))<hp and wet(a),"ЛКМ попал: 8 маны, урон и вода на одной цели")
 var ring:=w.get_node_or_null("ВодныйОтклик") as MeshInstance3D
 ok(ring!=null and not (ring.material_override as StandardMaterial3D).no_depth_test,"только настоящее попадание создаёт depth-tested отклик")
 await ticks(4)
 if "--field-shots" in OS.get_cmdline_user_args():
  w.cam.global_transform=fixed_camera
  await snap("05-water-early")
 await ticks(7)
 if "--field-shots" in OS.get_cmdline_user_args():
  w.cam.global_transform=fixed_camera
  await snap("06-water-fade")
 await ticks(1)
 w.cam.size=fixed_zoom
 var reduced:=Vector2(a.position.x-before.x,a.position.z-before.z).length()
 print("WATER_MOVE ",normal," → ",reduced)
 ok(normal>.3 and reduced>0. and reduced<normal*.85 and reduced>normal*.74 and not wet(b),"реальное продвижение волка сократилось около 20%, второй волк не замедлен")
 aim_water()
 ok(not w.panel.aim and near(w.mp,32.),"во время отката повторное наведение не списывает ману и не складывает статус")
 ok(w.panel.assign[4]==10000 and w.panel.assign[5]<0,"свой выбранный слот остаётся, шестой не занят")
 await ticks(85)
 ok(not wet(a) and near(w.encounter_movement_factor(a),1.) and not is_instance_valid(ring),"после 1,5 с обычная скорость вернулась")
 await ticks(78)
 w.mp=40.
 pose(b.position+Vector3(0.,0.,4.))
 await ticks(3)
 var other_hp:float=b.get_meta("hp")
 var miss_seed:=-1
 for n in 600:
  seed(n)
  if randf()>.97:
   miss_seed=n
   break
 ok(miss_seed>=0,"изолированный тест настоящего боевого промаха")
 cast_at(b,miss_seed)
 ok(near(w.mp,32.) and near(float(b.get_meta("hp")),other_hp) and not wet(b) and w.get_node_or_null("ВодныйОтклик")==null,"попытка по другой цели с боевым промахом платная, замедления и урона нет")
 await ticks(168)
 w.mp=40.
 w.follow()
 aim_water()
 mouse(w.cam.unproject_position(w.story.ground(w.hero.position+Vector3(3.5,0.,0.))))
 ok(near(w.mp,40.) and not w.panel.aim and not wet(b) and w.get_node_or_null("ВодныйОтклик")==null,"пустая точка отменяет наведение без расхода")
 pose(b.position+Vector3(0.,0.,11.))
 await ticks(5)
 cast_at(b)
 ok(near(w.mp,40.) and not wet(b),"враг за пределами дальности: ни расхода, ни эффекта")
 pose(b.position+Vector3(0.,0.,4.))
 await ticks(4)
 w.mp=7.
 cast_at(b)
 ok(near(w.mp,7.) and not wet(b) and w.get_node_or_null("ВодныйОтклик")==null,"нехватка маны не запускает удар, нет отрицательного запаса")
 w.mp=40.
 w.follow()
 var no_cast_hp:float=b.get_meta("hp")
 key(KEY_1)
 ok(w.panel.aim and w.panel.aim_id==1,"Пламя осталось отдельной штатной кнопкой")
 seed(1235)
 mouse(w.cam.unproject_position(b.position))
 ok(near(w.mp,30.) and float(b.get_meta("hp"))<no_cast_hp and not wet(b),"Пламя платит прежние 10 маны, наносит урон без воды")
 w.mp=40.
 cast_at(b)
 ok(wet(b) and not wet(a),"успешная смена: эффект на второй выбранной цели, не на предыдущей")
 m=await return_menu()
 var cfg:=ConfigFile.new()
 cfg.load("user://test-ui.cfg")
 var progress:Array=cfg.get_value("session","progress",[])
 ok(progress.size()>5 and progress[5]==[1,5,-1,-1,10000,-1] and not FileAccess.get_file_as_string("user://test-ui.cfg").contains("water_slow_until"),"CFG хранит только осознанное назначение, не эффект")
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 ok(w.tree_route().has(55) and w.panel.assign==[1,5,-1,-1,10000,-1] and w.water.ready_at==0. and w.get_node_or_null("ВодныйОтклик")==null,"Continue восстанавливает выбранный слот без таймера и дубликатов")
 pose(Vector3(-166.9,0,-242.3))
 await ticks(8)
 key(KEY_E)
 await ticks(16)
 w=current_scene
 if not ok(w.crypt and w.terrain.get_node_or_null("Склеп/Босс")!=null,"штатный переход в настоящий склеп"):quit(94);return
 var west_start:=Vector3(-15.00234,-2.009074,-18.56388)
 var west_goal:=Vector3(-15.3,-2.,-13.)
 w.hero.position=west_start
 await ticks(8)
 w.follow()
 var west_pixel:Vector2=w.cam.unproject_position(west_goal)
 ok(w.panel.assign[2]<0 and w.panel.slots[2].get_global_rect().has_point(west_pixel) and w.panel.assign[4]==10000,"на земле под ПКМ третья ячейка пуста, вода по-прежнему в пятой")
 var motion:=InputEventMouseMotion.new()
 motion.position=west_pixel
 motion.global_position=west_pixel
 root.push_input(motion,true)
 await process_frame
 mouse(west_pixel,MOUSE_BUTTON_RIGHT)
 for i in 145:
  if w.hero.position.distance_to(west_goal)<.53:break
  await ticks(1)
 ok(w.hero.position.distance_to(west_goal)<.53 and not w.chase and w.target==null,"ПКМ в пустую ячейку реально ведёт по открытому полу без атаки или каста")

 var boss:Node3D=w.terrain.get_node("Склеп/Босс")
 # A fixture places the hero inside the real arena only; no gate or boss data edited.
 pose(boss.position+Vector3(0.,0.,1.4))
 await ticks(8)
 var original_hp:float=boss.get_meta("hp")
 w.mp=40.
 cast_at(boss)
 ok(near(w.mp,32.) and float(boss.get_meta("hp"))<original_hp and not wet(boss),"на реальном боссе урон есть, замедления нет")
 print("WATER_CANDIDATE_FAIL ",failed)
 quit(failed)

func cost_slot_path(starter:Array,on:bool):
 await card(55)
 if not on:
  ok(seek(w.panel,"Назначить на свободную клавишу")==null,"старая версия не показывает новое назначение")
  key(KEY_TAB)
  await ticks()
  return
 var k1:=seek(w.panel.skill_card,"1")
 ok(k1 is Button and k1.disabled,"занятая клавиша Пламени не доступна для замены")
 # Use card buttons, not setting assign or calling bind_slot directly.
 var k3:=seek(w.panel.skill_card,"3")
 if not ok(k3 is Button and not k3.disabled,"свободная кнопка 3 доступна"):return
 mouse(k3.get_global_rect().get_center())
 await ticks()
 ok(w.panel.assign[2]==10000 and w.panel.assign[0]==starter[0] and w.panel.iconset[2].texture!=null,"вода назначается на 3 с существующей водной иконкой; Пламя не вытеснено")
 key(KEY_TAB)
 await ticks()
 await card(55)
 var k5:=seek(w.panel.skill_card,"5")
 if not ok(k5 is Button and not k5.disabled,"свободная кнопка 5 доступна"):return
 mouse(k5.get_global_rect().get_center())
 await ticks()
 ok(w.panel.assign[4]==10000 and w.panel.assign[2]<0 and w.panel.assign.count(10000)==1,"перенос 3→5 освободил 3, не создал дубля")
 key(KEY_3)
 ok(not w.panel.aim,"прошлая клавиша больше не наводит")
 await snap("03-slot-water")
