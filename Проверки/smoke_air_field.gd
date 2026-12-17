extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("AIR_FIELD ", "OK " if b else "FAIL ",t)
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
 var resume:bool="--air-continue" in args
 if "--test-ui" not in args or FileAccess.file_exists("user://test-ui.cfg")!=resume:quit(91);return
 var on:bool="--air-candidate" in args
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
  await verify_continue(m)
  return
 await click(m,"Новая игра")
 m.choice_controls["class"].select(1)
 m.choice_controls["class"].item_selected.emit(1)
 m.entry.text="Воздух: проверка"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 ok(not w.can_assign_skill(10001),"до 43 не назначается")
 grow(12)
 key(KEY_TAB)
 await ticks()
 for id in [11,30,42,55]:await buy(id)
 var old_speed:float=w.walking_speed()
 var old_slots:Array=w.panel.assign.duplicate()
 await buy(43)
 await card(43)
 ok(near(w.walking_speed(),old_speed+.2),"старый +1 к скорости применяется")
 await snap("01-air-card")
 ok(w.panel.assign==old_slots and w.panel.assign.size()==6,"изучение не заполняет и не заменяет слоты")
 if not on:
  ok(not w.can_assign_skill(10001),"в базе активного Воздуха нет")
  key(KEY_TAB)
  await ticks()
  key(KEY_M)
  await ticks(6)
  await snap("02-world-map")
  print("AIR_FIELD_BASE_FAIL ",failed)
  quit(failed)
  return
 ok(w.can_assign_skill(10001) and not w.Branches.NODE.has(10001) and w.Branches.LIVE_COUNT==103,"активный ID отдельный, 100+3 неизменно")
 ok(not w.Branches.is_live(125) and not w.Branches.is_live(165) and not w.Branches.is_live(168),"Ледяное стекло и проектные узлы закрыты")
 var flame:=seek(w.panel.skill_card,"1")
 ok(flame is Button and flame.disabled,"чужой занятый слот недоступен")
 await click(w.panel.skill_card,"3")
 ok(w.panel.assign[2]==10001 and w.panel.assign[0]==1,"штатная добровольная привязка Air к 3, Пламя остаётся")
 key(KEY_TAB)
 await ticks()
 await card(43)
 await click(w.panel.skill_card,"4")
 ok(w.panel.assign[2]==-1 and w.panel.assign[3]==10001,"перенос через карточку освобождает старую ячейку")
 key(KEY_TAB)
 await ticks()
 await card(55)
 await click(w.panel.skill_card,"5")
 ok(w.panel.assign[3]==10001 and w.panel.assign[4]==10000 and w.panel.assign[0]==1,"Вода, Воздух и Пламя не вытесняют друг друга")
 if "--air-visual" in args:
  key(KEY_M)
  await ticks(6)
  await snap("02-world-map")
  key(KEY_ESCAPE)
  await ticks()
 pose(Vector3(-48.,0.,-163.))
 await ticks(16)
 var a:=wolf()
 if not ok(is_instance_valid(a),"настоящий волк"):quit(93);return
 await approach(a)
 # The existing wolf AI is paused only in the fixture, to isolate one-frame displacement.
 w.set_physics_process(false)
 var first:Vector3=a.global_position
 var dir:=Vector3(first.x-w.hero.global_position.x,0.,first.z-w.hero.global_position.z).normalized()
 var old_hp:float=a.get_meta("hp")
 var old_hero:Vector3=w.hero.global_position
 w.mp=40.
 key(KEY_4)
 ok(w.panel.aim and w.panel.aim_id==10001,"клавиша 4 ставит воздушный прицел")
 mouse(w.cam.unproject_position(a.position),MOUSE_BUTTON_RIGHT)
 ok(not w.panel.aim and a.global_position==first and near(w.mp,40.),"ПКМ отменяет прицел без толчка/расхода")
 w.mp=5.9
 key(KEY_4)
 ok(not w.panel.aim and w.air.notice=="Не хватает маны." and near(w.mp,5.9),"Действительный отказ по мане")
 w.mp=40.
 key(KEY_4)
 var empty:Vector3=w.hero.position+Vector3(4.,0.,3.)
 empty.y=w.terrain.ground_y(empty.x,empty.z)
 mouse(w.cam.unproject_position(empty))
 ok(not w.panel.aim and w.air.notice=="Выбери цель." and near(w.mp,40.),"клик по пустому месту сообщает причину")
 var foe:=enemy(&"MOB-01-B")
 if not ok(is_instance_valid(foe),"вторая реальная цель для занятой позиции"):quit(94);return
 var foe_at:=foe.global_position
 foe.global_position=first+dir*.87+Vector3(-dir.z,0.,dir.x)*.59
 key(KEY_4)
 mouse(w.cam.unproject_position(a.position))
 ok(a.global_position==first and w.air.notice=="Место занято." and near(w.mp,40.),"занятая траектория не толкает и не тратит ману ["+w.air.notice+"]")
 foe.global_position=foe_at
 var stand:=block(first+Vector3.UP*2.,Vector3(1.05,1.,1.05))
 await ticks()
 a.global_position=first+Vector3.UP*2.5
 var raised:Vector3=a.global_position
 var ledge:bool=w.air.cast(w,a)
 ok(not ledge and a.global_position==raised and w.air.notice in ["Впереди нет опоры.","Нельзя толкнуть с обрыва."] and near(w.mp,40.),"крутой обрыв: недостаток опоры без расхода")
 a.global_position=first
 stand.queue_free()
 await ticks()
 var wall:=block(first+dir*.82+Vector3.UP*.74,Vector3(1.7,1.48,.15))
 await ticks()
 key(KEY_4)
 mouse(w.cam.unproject_position(a.position))
 ok(a.global_position==first and w.air.notice=="Впереди препятствие." and near(w.mp,40.) and w.air.ready_at==0.,"физическая стенка отменяет толчок и не создаёт откат")
 wall.queue_free()
 await ticks()
 key(KEY_4)
 mouse(w.cam.unproject_position(a.position))
 var shifted:Vector3=a.global_position
 ok(near(Vector2(shifted.x-first.x,shifted.z-first.z).length(),1.2) and near(w.mp,34.) and near(w.air.ready_at-w.air.clock,4.),"ЛКМ по волку: 1,2 м, 6 маны, 4 с")
 ok(near(float(a.get_meta("hp")),old_hp) and not wet(a) and w.hero.global_position==old_hero,"без урона, замедления и Рывка героя")
 var flash:Node=w.get_node_or_null("ВоздушныйОтклик")
 ok(flash is MeshInstance3D and not flash.material_override.no_depth_test,"короткий отклик есть только после успеха; включён depth-test")
 key(KEY_4)
 ok(not w.panel.aim and w.air.notice=="Толчок ещё восстанавливается." and near(w.mp,34.),"горячая клавиша на откате сообщает причину")
 if "--air-visual" in args:
  # Same real actor, staged on unobstructed existing road, detail zoom only for this A/B.
  put_at(a,Vector3(-42.,0.,-157.8))
  pose(Vector3(-37.8,0.,-157.0))
  w.follow()
  w.cam.size=12.
  await ticks(8)
  w.mp=40.
  w.air.clock=w.air.ready_at
  w.panel.next_ui=0
  await ticks(2)
  await snap("03-air-before")
  var camera:Transform3D=w.cam.global_transform
  key(KEY_4)
  mouse(w.cam.unproject_position(a.position))
  w.panel.next_ui=0
  await ticks(3)
  ok(near(w.mp,34.) and w.cam.global_transform==camera,"открытая дорога: штатный ЛКМ и та же камера для A/B")
  await snap("04-air-impact")
  print("AIR_FIELD_VISUAL_FAIL ",failed)
  quit(failed)
  return
 w.set_physics_process(true)
 await ticks(10)
 await approach(a)
 a.set_meta("hp",float(a.get_meta("max_hp")))
 w.mp=40.
 old_hp=a.get_meta("hp")
 cast_at(a)
 ok(near(w.mp,32.) and float(a.get_meta("hp"))<old_hp and wet(a),"старый Водный импульс сохраняет цену, урон и замедление")
 await ticks(100)
 if is_instance_valid(a) and not a.is_queued_for_deletion():
  await approach(a)
  a.set_meta("hp",float(a.get_meta("max_hp")))
  w.mp=40.
  var flame_ready:float=w.cooldowns[1]
  key(KEY_1)
  seed(1235)
  mouse(w.cam.unproject_position(a.position))
  ok(near(flame_ready,0.) and w.cooldowns[1]>0. and near(w.mp,30.),"Пламя целится и расходует прежнюю ману")
 m=await return_menu()
 var cfg:=ConfigFile.new()
 ok(cfg.load("user://test-ui.cfg")==OK and cfg.has_section_key("session","progress"),"настоящий сейв после выхода")
 ok(not FileAccess.get_file_as_string("user://test-ui.cfg").contains("air_ready_at"),"откат не сериализован")
 if "--air-save-only" in args:
  print("AIR_FIELD_SAVE_FAIL ",failed)
  quit(failed)
  return
 await verify_continue(m)

func verify_continue(m):
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 ok(w.learned_skill(43) and w.panel.assign.size()==6 and w.panel.assign[0]==1 and w.panel.assign[3]==10001 and w.panel.assign[4]==10000 and w.air.ready_at==0.,"Continue сохраняет назначения, не сеансовый откат")
 pose(Vector3(-166.9,0,-242.3))
 await ticks(8)
 key(KEY_E)
 await ticks(16)
 w=current_scene
 var boss:Node3D=w.terrain.get_node_or_null("Склеп/Босс")
 if not ok(w.crypt and is_instance_valid(boss),"E приводит к настоящему Ратнику"):quit(96);return
 pose(boss.position+Vector3(0.,0.,1.4))
 await ticks(6)
 w.set_physics_process(false)
 var at:Vector3=boss.global_position
 var hp:float=boss.get_meta("hp")
 w.mp=40.
 w.follow()
 key(KEY_4)
 mouse(w.cam.unproject_position(boss.position))
 ok(w.air.notice=="Босса нельзя оттолкнуть." and boss.global_position==at and near(float(boss.get_meta("hp")),hp) and near(w.mp,40.) and w.air.ready_at==0.,"штатный ЛКМ на Ратнике сообщает иммунитет, не тратит ману")
 # Empty-HUD RMB on the previously audited tile kind remains an independent regression.
 print("AIR_FIELD_FAIL ",failed)
 quit(failed)

func block(at:Vector3,size:Vector3)->StaticBody3D:
 var body:=StaticBody3D.new()
 var shape:=CollisionShape3D.new()
 var box:=BoxShape3D.new()
 box.size=size
 shape.shape=box
 body.add_child(shape)
 w.add_child(body)
 body.global_position=at
 return body
