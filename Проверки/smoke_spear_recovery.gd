extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("RECOVERY ", "OK " if b else "FAIL ",t)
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
 if "--test-ui" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://test-ui.cfg"):
  quit(91);return
 var expanded:bool="--expanded" in OS.get_cmdline_user_args()
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks()
 var m=current_scene
 await click(m,"Новая игра")
 m.entry.text="Копьё: восстановление"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 var ids:=[112,248]
 var count:=0
 for id:int in w.Branches.NODE:
  if w.Branches.is_live(id) and not w.Branches.HYBRIDS.has(id):count+=1
 ok(count==(100 if expanded else 95) and w.Branches.LIVE_COUNT==count+3,"число обычных "+str(count))
 ok(111 in w.Branches.all_links(112) and 194 in w.Branches.all_links(248),"два существующих ребра")
 key(KEY_TAB)
 await ticks()
 await card(112)
 await snap("01-node-112")
 key(KEY_TAB)
 await ticks()
 if not expanded:
  ok(not w.Branches.is_live(112) and not w.Branches.is_live(248),"прежняя версия оставляет узлы проектными")
  print("SPEAR_RECOVERY_FAIL ",failed)
  quit(failed)
  return
 grow(24)
 ok(not w.can_learn(112) and not w.can_learn(248),"закрытый сектор не даёт купить")
 w.award_book(w.PATH_BOOK,"qa_recovery_sector")
 ok(w.unlock_sector(4),"реально потрачена книга открытия Копья")
 ok(not w.can_learn(112) and not w.can_learn(248),"без прямых предков нельзя даже с открытым сектором")
 for id in [27,38,52,4,76,77,108,111,149,150,194]:
  ok(w.learned_skill(id) or w.learn_skill(id),"штатный связанный предок "+str(id))
 w.level=23
 ok(not w.can_learn(248),"ранг скидки недоступен до уровня 24")
 w.level=24
 w.bag["wood"]=2
 w.bag["ore"]=1
 ok(w.craft_item("spear") and w.equip_weapon("spear"),"штатный рецепт и копьё")
 pose(Vector3(-48.,0.,-163.))
 await ticks(12)
 var mob:=wolf()
 if not ok(mob!=null,"реальный волк Волчьей кромки"):quit(93);return
 mob.set_meta("timer",999.)
 pose(mob.position+Vector3(1.7,0.,0.))
 await ticks(4)
 var fresh_hp:float=mob.get_meta("hp")
 mouse(w.cam.unproject_position(mob.position),MOUSE_BUTTON_RIGHT)
 for i in 12:
  if w.cooldowns[0]>0.:break
  await ticks(1)
 ok(w.cooldowns[0]>=.81 and w.cooldowns[0]<=.82,"реальный ПКМ запускает прежнее восстановление 0,82 с")
 await ticks(13)
 ok(float(mob.get_meta("hp"))<fresh_hp,"предыдущие ранги и попадание работают")
 w.chase=false
 await wait_attack()
 key(KEY_TAB)
 await ticks()
 for id in ids:
  await buy(id)
  await snap("learned-"+str(id))
 await card(0)
 await snap("02-attack-recovery")
 key(KEY_TAB)
 await ticks()
 mob.set_meta("hp",float(mob.get_meta("max_hp")))
 pose(Vector3(-45.,0.,-163.))
 await ticks(6)
 var rp=w.ranged_weapon
 ok(near(rp.spear_cost(),4.),"на месте скидки нет")
 var from:Vector3=w.hero.position
 mouse(w.cam.unproject_position(w.story.ground(from+Vector3(0.,0.,2.8))),MOUSE_BUTTON_RIGHT)
 await ticks(34)
 ok(w.hero.position.distance_to(from)>2. and near(rp.spear_travel,2.) and near(rp.spear_cost(),1.),"третий ранг снижает реальную цену до минимальной 1 после 2 м")
 pose(mob.position+Vector3(1.7,0.,0.))
 var oldhp:float=mob.get_meta("hp")
 var paid:float=w.fatigue
 seed(1235)
 ok(launch(mob) and near(w.fatigue-paid,1.) and near(w.cooldowns[0],.80),"боевой запуск списывает ровно 1 и выставляет 0,80 с")
 await ticks(15)
 ok(float(mob.get_meta("hp"))<oldhp,"подтверждён урон реальному волку")
 ok(not launch(mob),"до истечения новый выпад блокируется")
 await ticks(36)
 ok(w.cooldowns[0]<=0. and near(rp.spear_cost(),4.),"после реального тика готово; без новых шагов цена снова 4")
 ok(w.set_weapon("sword") and near(w.skill_cooldown(0),.65),"снижение не наследуется мечом")
 ok(w.set_weapon("spear"),"вернули копьё")
 var before:int=w.skill_points
 m=await pause_back()
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 ok(ids.all(func(id):return w.learned_skill(id)) and before==w.skill_points and w.weapon_id=="spear","Continue сохраняет оба ID, цену и копьё")
 ok(near(w.ranged_weapon.weapon_cooldown("spear"),.80) and near(w.ranged_weapon.spear_cost(),4.),"Continue вернул восстановление без переноса окна шагов")
 print("SPEAR_RECOVERY_FAIL ",failed)
 quit(failed)
