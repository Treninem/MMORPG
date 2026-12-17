extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("BOW_RANK ", "OK " if b else "FAIL ",t)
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
func learn_old(target:int)->bool:
 for round in 12:
  if w.learned_skill(target):return true
  if w.can_learn(target):return w.learn_skill(target)
  for id:int in w.Branches.NODE:
   if w.Branches.NODE[id][5]==2 and w.Branches.NODE[id][4]<=2 and w.can_learn(id):w.learn_skill(id)
 return false
func return_menu():
 key(KEY_ESCAPE)
 await ticks()
 await click(w,"В главное меню")
 await click(w,"Да")
 await ticks(12)
 return current_scene
func shot(mark:Node3D)->Dictionary:
 w.follow()
 mouse(w.cam.unproject_position(mark.position),MOUSE_BUTTON_RIGHT)
 for i in 55:
  if not w.ranged_weapon.flight.is_empty():
   var projectile:Dictionary=w.ranged_weapon.flight[0]
   w.chase=false
   w.target=null
   return projectile
  await ticks(1)
 w.chase=false
 return {}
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
 m.entry.text="Лук: проверка рангов"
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
 await card(179)
 await snap("01-node-179")
 key(KEY_TAB)
 await ticks()
 var ids:=[179,237,299]
 var old:=[65,67,97,99,100,136,140,183,235,138,234]
 var count:=0
 for id:int in w.Branches.NODE:
  if w.Branches.is_live(id) and not w.Branches.HYBRIDS.has(id):count+=1
 ok(count==(101 if expanded else 92) and w.Branches.LIVE_COUNT==count+3,"обычных "+str(count))
 ok(136 in w.Branches.all_links(179) and 140 in w.Branches.all_links(237) and 235 in w.Branches.all_links(299),"три старых ребра")
 if not expanded:
  ok(not w.Branches.is_live(179),"базовая карточка проектная")
  print("BOW_RANK_FAIL ",failed)
  quit(failed)
  return
 while w.level<32:w.earn(w.next_xp())
 ok(not w.can_learn(179) and not w.can_learn(299),"чужой сектор не открывает узлы")
 w.award_book(w.PATH_BOOK,"qa_new_bow_sector")
 ok(w.unlock_sector(2) and w.bag.get(w.PATH_BOOK,0)==0,"открытие за реальную книгу")
 ok(not w.can_learn(179) and not w.can_learn(237) and not w.can_learn(299),"без прямых предшественников запрещено")
 ok(learn_old(47),"старый маршрут до 47")
 for id in old:ok(w.learn_skill(id),"старый ID "+str(id))
 var level_before:int=w.level
 w.level=27
 ok(not w.can_learn(299),"ранг дальности закрыт до уровня 28")
 w.level=level_before
 var base_crit:float=w.branch_bonus("bow_crit")
 var base_melee:float=w.attack_stats(0).crit
 w.bag["wood"]=2
 w.bag["fiber"]=2
 ok(w.craft_item("bow") and w.equip_weapon("bow") and near(w.ranged_weapon.reach(),12.8),"реальный лук, прежняя дальность 12,8 м")
 key(KEY_TAB)
 await ticks()
 for id in ids:
  await buy(id)
  await snap("learned-"+str(id))
 key(KEY_TAB)
 await ticks()
 ok(near(w.branch_bonus("bow_crit"),base_crit+.01) and near(w.ranged_weapon.reach(),13.),"+1 п.п. к криту; дальность 13,0 м")
 pose(Vector3(-48.,0.,-163.))
 await ticks(13)
 var mob:=wolf()
 if not ok(mob!=null,"реальный волк Волчьей кромки"):quit(93);return
 mob.set_meta("timer",999.)
 var pos:Vector3=mob.position
 pose(pos+Vector3(0.,0.,12.90))
 await ticks(8)
 var dist:float=w.hero.position.distance_to(mob.position)
 ok(dist>12.8 and dist<13. and not w.ranged_weapon.allowed(mob,12.8) and w.ranged_weapon.allowed(mob,13.),"13 м принимают цель вне старой границы "+str(dist))
 var incoming:Dictionary=await shot(mob)
 if not ok(not incoming.is_empty() and incoming.get("release_distance",0.)>12.8,"реальный ПКМ выпускает настоящую стрелу вне 12,8 м"):quit(94);return
 var after_packet:Dictionary=w.ranged_weapon.hit_packet(incoming,mob)
 var control:Dictionary=incoming.duplicate(true)
 control.bonuses.bow_crit=base_crit
 var old_packet:Dictionary=w.ranged_weapon.hit_packet(control,mob)
 ok(near(after_packet.stats.crit-old_packet.stats.crit,.01) and near(after_packet.packet.physical,old_packet.packet.physical),"пакет настоящей стрелы меняет шанс, не базовый урон")
 # Choose a real RNG outcome strictly between the previous and new critical thresholds.
 var chosen:=-1
 for n in 6000:
  seed(n)
  var draw_hit:=randf()
  var draw_crit:=randf()
  if draw_hit<.94 and draw_crit>old_packet.stats.crit and draw_crit<after_packet.stats.crit:
   chosen=n
   break
 var target_hp:float=mob.get_meta("hp")
 var armor:float=mob.get_meta("armor",0.)
 var control_target:Dictionary={"hp":target_hp,"physical":armor}
 var crit_target:Dictionary=control_target.duplicate()
 var battle=w.Battle
 if ok(chosen>=0,"честный тест граничного RNG"):
  seed(chosen)
  var normal:float=battle.strike(old_packet.stats,control_target,old_packet.packet)
  seed(chosen)
  var critical:float=battle.strike(after_packet.stats,crit_target,after_packet.packet)
  ok(critical>normal,"на одном исходе RNG усиленная стрела критует, прежняя нет")
  # Physics frames signal before the body's _physics_process. Set RNG again for the actual projectile's impact.
  while not w.ranged_weapon.flight.is_empty() and float(w.ranged_weapon.flight[0].remaining)>1./60.:
   await ticks(1)
  seed(chosen)
  await ticks(1)
  ok(near(mob.get_meta("hp"),crit_target.hp),"попавшая стрела нанесла рассчитанный критический урон реальному волку")
 ok(w.set_weapon("sword") and near(w.attack_stats(0).crit,base_melee) and near(w.ranged_weapon.reach(),1.9),"меч не получает луковой дальности и крит-шанса")
 ok(w.set_weapon("bow"),"вернули лук")
 var before:int=w.skill_points
 m=await return_menu()
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 ok(ids.all(func(id):return w.learned_skill(id)) and before==w.skill_points and w.weapon_id=="bow","Continue хранит ID, цену и лук")
 ok(near(w.ranged_weapon.reach(),13.) and near(w.branch_bonus("bow_crit"),base_crit+.01),"оба реальных бонуса остаются после Continue")
 print("BOW_RANK_FAIL ",failed)
 quit(failed)
