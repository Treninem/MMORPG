extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("LUNGE ", "OK " if b else "FAIL ",t)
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
func launch(mark:Node3D)->bool:
 var before:float=w.cooldowns[0]
 w.target=mark
 w.cast_skill(0,true)
 return w.cooldowns[0]>before
func wait_attack():
 w.chase=false
 await ticks(60)
func pause_back():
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
 var expanded:bool="--expanded" in OS.get_cmdline_user_args()
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks()
 var m=current_scene
 if legacy:
  await click(m,"Играть")
  await click(m,"Продолжить")
  await ticks(12)
  w=current_scene
  ok("story" in w and w.weapon_id=="spear" and w.fatigue>35. and near(w.ranged_weapon.reach(),3.55),"старый настоящий сейв подхватил копьё, усталость и прежнюю дальность")
  ok(not w.learned_skill(111) and near(w.ranged_weapon.spear_cost(),4.),"старый сейв не выдаёт новые узлы")
  await ticks(8)
  ok(w.panel.bars[3].tooltip_text.contains("Обычный выпад: 4"),"старая загрузка показывает стоимость и запас")
  await snap("03-legacy")
  print("SPEAR_LUNGE_FAIL ",failed)
  quit(failed)
  return
 await click(m,"Новая игра")
 m.entry.text="Копьё: проверка"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 key(KEY_TAB)
 await ticks()
 await card(111)
 await snap("01-node-111")
 key(KEY_TAB)
 await ticks()
 var ids:=[111,149,150,194]
 var count:=0
 for id:int in w.Branches.NODE:
  if w.Branches.is_live(id) and not w.Branches.HYBRIDS.has(id):count+=1
 ok(count==(101 if expanded else 88) and w.Branches.LIVE_COUNT==count+3,"число обычных "+str(count))
 ok(77 in w.Branches.all_links(111) and 108 in w.Branches.all_links(149) and 111 in w.Branches.all_links(150) and 150 in w.Branches.all_links(194),"четыре старых ребра")
 w.bag["wood"]=2
 w.bag["ore"]=1
 ok(w.craft_item("spear") and w.equip_weapon("spear"),"штатный рецепт и физическое копьё")
 if expanded:
  key(KEY_TAB)
  await ticks()
  await card(0)
  await snap("02-cost-and-reserve")
  key(KEY_TAB)
  await ticks()
 pose(Vector3(-48.,0.,-163.))
 await ticks(12)
 var mob:=wolf()
 if not ok(mob!=null,"реальный волк Волчьей кромки"):quit(93);return
 mob.set_meta("timer",999.)
 pose(mob.position+Vector3(1.7,0.,0.))
 await ticks(4)
 var fresh_hp:float=mob.get_meta("hp")
 var em:Vector2=w.cam.unproject_position(mob.position)
 # The visible combat path receives an actual RMB. No synthetic damage.
 mouse(em,MOUSE_BUTTON_RIGHT)
 for i in 45:
  if float(mob.get_meta("hp"))<fresh_hp:break
  await ticks(1)
 ok(float(mob.get_meta("hp"))<fresh_hp,"обычный ПКМ наносит реальный урон свежим героем")
 ok(w.fatigue>2. if expanded else near(w.fatigue,0.),"расход на свежем герое: "+str(w.fatigue))
 if not expanded:
  if "--legacy-save" in OS.get_cmdline_user_args():
   w.fatigue=42.
   await pause_back()
   var old_cfg:=ConfigFile.new()
   ok(old_cfg.load("user://test-ui.cfg")==OK and float(old_cfg.get_value("session","progress",[])[7])>40.,"старый релиз записал настоящий CFG с усталостью и копьём")
  print("SPEAR_LUNGE_FAIL ",failed)
  quit(failed);return
 w.chase=false
 await wait_attack()
 w.fatigue=98.
 pose(mob.position+Vector3(1.7,0.,0.))
 var old:float=w.fatigue
 ok(not launch(mob) and near(w.fatigue,old) and w.ranged_weapon.swing.is_empty(),"недостаток запаса не запускает удар и не уводит ниже нуля")
 w.chase=true
 await ticks(1)
 ok(w.hud.text.contains("выносливости"),"понятная причина отказа в бою")
 w.chase=false
 await open_skills(ids)
 w.fatigue=15.
 pose(Vector3(-45.,0.,-163.))
 var rp=w.ranged_weapon
 # Standing and relocation do not count as actual movement.
 await ticks(12)
 ok(near(rp.spear_cost(),4.),"на месте полной цены не избежать")
 var from:Vector3=w.hero.position
 mouse(w.cam.unproject_position(w.story.ground(from+Vector3(0.,0.,2.8))),MOUSE_BUTTON_RIGHT)
 await ticks(34)
 ok(w.hero.position.distance_to(from)>2. and near(rp.spear_travel,2.) and near(rp.spear_cost(),2.),"два ранга уменьшают реальную цену с 4 до 2 после движения ≥2 м")
 ok(near(rp.reach(),3.79),"два ранга дают копью 3,79 м")
 pose(mob.position+Vector3(3.66,0.,0.))
 mob.set_meta("hp",float(mob.get_meta("max_hp")))
 var hp:float=mob.get_meta("hp")
 var paid:float=w.fatigue
 ok(launch(mob) and near(w.fatigue-paid,2.) and near(rp.spear_travel,0.),"вне прежних 3,55 м выполнил выпад ценой 2, движение израсходовано")
 await ticks(13)
 ok(float(mob.get_meta("hp"))<hp,"удар вне прежней дальности реально наносит урон")
 await wait_attack()
 ok(near(rp.spear_cost(),4.),"без нового движения следующий выпад снова стоит 4")
 ok(w.set_weapon("sword") and near(rp.reach(),1.9),"меч не получает потери дальности или копейного бонуса")
 ok(w.set_weapon("spear"),"вернули копьё")
 w.fatigue=31.
 var before:int=w.skill_points
 m=await pause_back()
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 ok(ids.all(func(id):return w.learned_skill(id)) and before==w.skill_points and w.weapon_id=="spear","Continue сохраняет четыре ID, цену и копьё")
 ok(near(w.ranged_weapon.reach(),3.79) and near(w.ranged_weapon.spear_cost(),4.) and w.fatigue>28.,"Continue сохраняет суммарную дальность и запас; шаги не переносятся")
 print("SPEAR_LUNGE_FAIL ",failed)
 quit(failed)
func open_skills(ids:Array):
 grow(20)
 ok(w.learned_skill(4) or w.sectors.find(4)<0,"чужой класс не открывает сектор автоматически")
 ok(not w.can_learn(111),"без сектора Копья узел закрыт")
 w.award_book(w.PATH_BOOK,"qa_spear_sector")
 ok(w.unlock_sector(4),"реально потрачена книга открытия Копья")
 ok(not w.can_learn(111) and not w.can_learn(150),"нет прямых предшественников")
 for id in [27,38,52,4,76,77,108]:
  if w.Branches.NODE[id][5]!=4:continue
  ok(w.learned_skill(id) or w.learn_skill(id),"штатный связанный предок "+str(id))
 grow(25)
 key(KEY_TAB)
 await ticks()
 for id in ids:
  await buy(id)
  await snap("learned-"+str(id))
 key(KEY_TAB)
 await ticks()
