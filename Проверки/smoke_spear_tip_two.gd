extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("SPEAR_TIP ", "OK " if b else "FAIL ",t)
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
 var args:=OS.get_cmdline_user_args()
 if "--test-ui" not in args or FileAccess.file_exists("user://test-ui.cfg"):quit(91);return
 var on:bool="--candidate" in args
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
 m.entry.text="Копьё: наконечник"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 grow(12)
 ok(not w.can_learn(113),"закрытый сектор: отказ")
 w.award_book(w.PATH_BOOK,"qa_tip_sector")
 ok(w.unlock_sector(4),"штатная книга открывает сектор Копья")
 key(KEY_TAB)
 await ticks()
 for id in [27,38,52,4,76,108,77,111]:await buy(id)
 ok(not w.can_learn(113),"без 112: отказ, даже когда 108 куплен")
 await buy(112)
 ok(112 in w.Branches.all_links(113),"точное существующее ребро 112→113")
 if on:ok(near(w.Branches.EXPANSION.CAPS["spear_outer_armor"],8.),"предельные 8 пунктов по реестру")
 await card(113)
 await snap("01-card")
 var count:=0
 for id:int in w.Branches.NODE:
  if w.Branches.is_live(id) and not w.Branches.HYBRIDS.has(id):count+=1
 ok(count==(100 if on else 99) and w.Branches.LIVE_COUNT==count+3,"ровно один обычный навык; 3 стыка без изменения")
 if not on:
  ok(not w.can_learn(113),"в исходнике карточка проектная")
  print("SPEAR_TIP_BASE_FAIL ",failed)
  quit(failed)
  return
 w.level=11
 ok(not w.can_learn(113),"на 11 уровне узел закрыт")
 w.level=12
 var b:=seek(w.panel.skill_card,"За очко")
 if not ok(b is Button and not b.disabled,"на 12 уровне кнопка доступна"):quit(94);return
 if "--tip-visual" in args:
  await buy(113)
  await ticks(8)
  await snap("02-pulse")
  await ticks(52)
  await snap("03-learned")
  print("SPEAR_TIP_VISUAL_FAIL ",failed)
  quit(failed)
  return
 key(KEY_TAB)
 await ticks()
 w.bag["wood"]=2
 w.bag["ore"]=1
 ok(w.craft_item("spear") and w.equip_weapon("spear"),"штатно изготовлено и надето копьё")
 pose(w.return_to())
 await ticks(10)
 var gate:Node3D=w.gateway
 w.follow()
 mouse(w.cam.unproject_position(gate.position+Vector3.UP*1.25))
 await ticks(14)
 w=current_scene
 if not ok("ooze" in w and is_instance_valid(w.ooze),"штатный береговой вход ведёт к настоящей слизи"):quit(93);return
 var foe:Node3D=w.ooze
 ok(near(foe.get_meta("armor",0.),2.) and w.weapon_id=="spear","штатные 2 брони слизи и то же копьё")
 var far:=2.8
 var close_dist:=2.1
 var first:=await landed(foe,far)
 var near_first:=await landed(foe,close_dist)
 key(KEY_TAB)
 await ticks()
 await card(113)
 var old:int=w.skill_points
 b=seek(w.panel.skill_card,"За очко")
 if not ok(b is Button and not b.disabled,"реальная кнопка покупки в гроте"):quit(94);return
 mouse(b.get_global_rect().get_center())
 ok(w.learned_skill(113) and w.skill_points==old-1,"реальная покупка списала ровно 1")
 var board:Control=w.panel.skill_board
 ok(board.pulse_id==113 and board.fog_dissolve_id==113,"штатный свет и дымка")
 await ticks()
 key(KEY_TAB)
 await ticks()
 var second:=await landed(foe,far)
 var near_second:=await landed(foe,close_dist)
 print("SPEAR_TIP MEASUREMENTS far ",first," → ",second," inner ",near_first," → ",near_second)
 ok(first>0. and near(second,first*51./50.),"внешняя треть на той же слизи: зачтено ещё 1 брони")
 ok(near(near_first,near_second) and near_first>0. and near(near_second,second*50./52.),"внутренняя зона не получает пробитие")
 var miss:=await landed(foe,far,true)
 ok(near(miss,0.) and near(float(foe.get_meta("armor")),2.),"промах не наносит урон и не меняет броню цели")
 var free_before:=float(w.ranged_weapon.weapon_reach("spear"))
 ok(near(free_before,3.55) and near(w.ranged_weapon.weapon_cooldown("spear"),.80),"дальность и открытый откат 112 не изменились")
 var points:int=w.skill_points
 m=await pause_back()
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(18)
 w=current_scene
 if not ok("ooze" in w and is_instance_valid(w.ooze),"Continue восстанавливает настоящий грот"):quit(96);return
 ok(w.learned_skill(113) and w.skill_points==points and w.weapon_id=="spear" and near(w.branch_bonus("spear_outer_armor"),2.),"Continue сохранил оба ранга и копьё")
 var restored:=await landed(w.ooze,far)
 ok(near(restored,second),"реальное попадание после Continue сохраняет бонус")
 print("SPEAR_TIP_FAIL ",failed)
 quit(failed)

func landed(mark:Node3D,distance:float,miss:=false)->float:
 # Suppress the foe's unrelated movement during the measurement, not strike math or input.
 w.tell_state="recover"
 w.timer_local=100.
 mark.set_meta("hp",86.)
 w.hp=w.max_hp()
 w.fatigue=0.
 pose(mark.position+Vector3(distance,0.,0.))
 await ticks(55)
 w.follow()
 var old_hp:float=mark.get_meta("hp")
 mouse(w.cam.unproject_position(mark.position),MOUSE_BUTTON_RIGHT)
 for i in 12:
  if not w.ranged_weapon.swing.is_empty():break
  await ticks(1)
 if not ok(not w.ranged_weapon.swing.is_empty() and w.target==mark,"штатный ПКМ запустил выпад в слизь"):return -999.
 w.chase=false
 var fixed_seed:=-1
 for n in 600:
  seed(n)
  var roll:=randf()
  var crit:=randf()
  if (roll>.97 if miss else roll<.90 and crit>.65):
   fixed_seed=n
   break
 var left:int=maxi(0,ceili(float(w.ranged_weapon.swing.remaining)*60.)-1)
 await ticks(left)
 # Seed at the final physics frame before Battle.strike, after any transient presentation.
 seed(fixed_seed)
 await ticks(3)
 return old_hp-float(mark.get_meta("hp"))
