extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("SWORD_CORRECTION ", "OK " if b else "FAIL ",t)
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
 m.entry.text="Меч: исправление промаха"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 grow(8)
 ok(not w.can_learn(82),"без сектора Меча покупка запрещена")
 w.award_book(w.PATH_BOOK,"qa_correction_sector")
 ok(w.unlock_sector(5),"штатная книга открывает сектор Меча")
 key(KEY_TAB)
 await ticks()
 for id in [6,40]:
  if not w.learned_skill(id):await buy(id)
 ok(not w.can_learn(82),"без 2 покупка запрещена")
 for id in [0,2]:
  if not w.learned_skill(id):await buy(id)
 ok(2 in w.Branches.all_links(82),"старое ребро 2→82")
 var count:=0
 for id:int in w.Branches.NODE:
  if w.Branches.is_live(id) and not w.Branches.HYBRIDS.has(id):count+=1
 ok(count==(101 if on else 100) and w.Branches.LIVE_COUNT==count+3,"один обычный навык; 3 стыка без изменения")
 await card(82)
 await snap("01-card")
 if not on:
  ok(not w.can_learn(82),"в базе проектная карточка")
  print("SWORD_CORRECTION_BASE_FAIL ",failed)
  quit(failed)
  return
 w.level=7
 ok(not w.can_learn(82),"на 7 уровне кнопка недоступна")
 w.level=8
 ok(w.can_learn(82),"с 8 уровня доступна покупка")
 if "--correction-visual" in args:
  var title:=seek(w.panel.skill_card,"Исправление промаха · 01")
  if ok(title is Label,"канонический заголовок целиком"):
   var font:=title.get_theme_font("font")
   ok(font.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,title.get_theme_font_size("font_size")).x<=title.size.x,"заголовок не обрезается")
  await buy(82)
  await ticks(8)
  await snap("02-pulse")
  await ticks(52)
  await snap("03-learned")
  print("SWORD_CORRECTION_VISUAL_FAIL ",failed)
  quit(failed)
  return
 key(KEY_TAB)
 await ticks()
 pose(Vector3(-48.,0.,-163.))
 await ticks(14)
 var foe:=wolf()
 if not ok(is_instance_valid(foe),"настоящий волк Волчьей кромки"):quit(93);return
 var threshold_seed:=roll_seed(.951,.959)
 var miss_seed:=roll_seed(.970,.989)
 var hit_seed:=roll_seed(.200,.900)
 ok(threshold_seed>=0 and miss_seed>=0 and hit_seed>=0,"зафиксированы честные игровые броски")
 seed(threshold_seed)
 var probe:=randf()
 print("SWORD_CORRECTION BASE_ROLL ",probe)
 ok(near(w.Battle.hit_chance({},{}),.95),"базовая точность 95%")
 var old_hit:=await swing(foe,threshold_seed)
 ok(near(old_hit,0.),"тот же бросок между 95% и 96% без ранга промахивается")
 key(KEY_TAB)
 await ticks()
 await card(82)
 var b:=seek(w.panel.skill_card,"За очко")
 if not ok(b is Button and not b.disabled,"реальная кнопка покупки"):quit(94);return
 var points:int=w.skill_points
 mouse(b.get_global_rect().get_center())
 var board:Control=w.panel.skill_board
 ok(w.learned_skill(82) and w.skill_points==points-1,"реальная покупка списала ровно 1")
 ok(board.pulse_id==82 and board.fog_dissolve_id==82,"штатная волна и дымка")
 await ticks()
 key(KEY_TAB)
 await ticks()
 ok(near(w.branch_bonus("sword_correction"),.01) and near(w.Battle.hit_chance({"accuracy":2.},{}),.96),"ранг даёт ровно +1 п.п., а не 1% от текущего шанса")
 await ticks(44)
 await select_foe(foe,3.8)
 ok(w.target==foe and w.hero.position.distance_to(foe.position)>w.skill_range(0) and near(w.cooldowns[0],0.),"цель выделена, но за радиусом, старый откат закончился") 
 seed(miss_seed)
 key(KEY_1)
 ok(near(w.cooldowns[0],0.) and w.sword_correction_until==0. and w.sword_correction_ready_at==0.,"уход за радиус не открывает окно")
 var visible:Array[Node3D]=[]
 for mob in w.enemies:
  if is_instance_valid(mob) and mob.visible:
   visible.append(mob)
   mob.hide()
 w.target=null
 seed(miss_seed)
 key(KEY_1)
 ok(w.target==null and w.sword_correction_until==0. and w.sword_correction_ready_at==0.,"без цели окно не появляется")
 for mob in visible:mob.show()
 foe.show()
 await select_foe(foe)
 var obstacle:=block(w.hero.position.lerp(foe.position,.5)+Vector3.UP*.65,Vector3(.14,1.3,1.7))
 await ticks()
 seed(miss_seed)
 key(KEY_1)
 ok(w.sword_correction_until==0. and w.sword_correction_ready_at==0.,"реальная стена не запускает ранга")
 obstacle.queue_free()
 await ticks(42)
 var hit:=await swing(foe,hit_seed)
 ok(hit>0. and w.sword_correction_until==0.,"обычное попадание не создаёт окно")
 var miss:=await swing(foe,miss_seed)
 var ready:float=w.sword_correction_ready_at
 var armed:float=w.sword_correction_until
 ok(near(miss,0.) and near(armed-w.sword_clock,3.) and near(ready-w.sword_clock,8.),"настоящий промах запускает окно 3 с и откат 8 с")
 var recovered:=await swing(foe,threshold_seed)
 ok(recovered>0. and w.sword_correction_until==0. and near(w.sword_correction_ready_at,ready),"тот же бросок теперь попал и съел одно окно")
 print("SWORD_CORRECTION MEASUREMENTS ",probe," damage ",old_hit," → ",recovered)
 var still_miss:=await swing(foe,threshold_seed)
 ok(near(still_miss,0.) and w.sword_correction_until==0. and near(w.sword_correction_ready_at,ready),"следующий и серия промахов в откате не заводят окно снова")
 await ticks(500)
 await swing(foe,miss_seed)
 ready=w.sword_correction_ready_at
 await ticks(196)
 var expired:=await swing(foe,threshold_seed)
 ok(near(expired,0.) and w.sword_correction_until<=w.sword_clock and near(w.sword_correction_ready_at,ready),"после 3 с бонус исчезает даже без удара")
 await ticks(500)
 await swing(foe,miss_seed)
 ready=w.sword_correction_ready_at
 w.bag["wood"]=2
 w.bag["ore"]=1
 ok(w.craft_item("spear") and w.equip_weapon("spear"),"штатно изготовлено и надето другое оружие")
 ok(w.sword_correction_until==0. and near(w.sword_correction_ready_at,ready),"смена оружия гасит окно и не обходит откат")
 await ticks(44)
 await select_foe(foe,2.4)
 mouse(w.cam.unproject_position(foe.position),MOUSE_BUTTON_RIGHT)
 for i in 15:
  if not w.ranged_weapon.swing.is_empty():break
  await ticks(1)
 ok(w.ranged_weapon.swing.get("id","")=="spear" and not w.ranged_weapon.swing.bonuses.has("sword_correction") and near(w.Battle.hit_chance(w.ranged_weapon.swing.stats,{}),.95),"реальный выпад копьём не получает точность Меча")
 w.chase=false
 await ticks(34)
 ok(w.equip_weapon("sword"),"вернули прежний меч")
 await ticks(500)
 await swing(foe,miss_seed)
 ok(w.sword_correction_until>w.sword_clock,"перед выходом реально есть действующее окно")
 points=w.skill_points
 m=await pause_back()
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 ok(w.learned_skill(82) and w.skill_points==points and w.weapon_id=="sword" and w.sword_correction_until==0. and w.sword_correction_ready_at==0.,"Continue сохраняет ранг, не боевое окно и не откат")
 pose(Vector3(-48.,0.,-163.))
 await ticks(16)
 foe=wolf()
 if not ok(is_instance_valid(foe),"реальный волк после Continue"):quit(97);return
 ok(near(await swing(foe,threshold_seed),0.) and w.sword_correction_until>w.sword_clock,"после загрузки первый удар опять без бонуса, но ранг снова может сработать")
 print("SWORD_CORRECTION_FAIL ",failed)
 quit(failed)

func roll_seed(lo:float,hi:float)->int:
 for n in 6000:
  seed(n)
  var r:=randf()
  var c:=randf()
  if r>=lo and r<hi and c>.65:return n
 return -1

func select_foe(foe:Node3D,distance:=1.7):
 foe.position=w.story.ground(Vector3(-42.,0.,-157.8))
 foe.set_meta("home",foe.position)
 foe.set_meta("timer",999.)
 if w.enemies.has(foe):foe.show()
 pose(foe.position+Vector3(distance,0.,0.))
 await ticks(2)
 w.follow()
 mouse(w.cam.unproject_position(foe.position))
 await ticks()
func swing(foe:Node3D,seed_value:int)->float:
 if not ok(is_instance_valid(foe) and not foe.is_queued_for_deletion(),"живая цель для удара"):return -999.
 await ticks(40)
 await select_foe(foe)
 if not ok(w.target==foe and w.panel.assign[0]==0,"ЛКМ выбрал волка, 1 — штатный удар"):return -999.
 foe.set_meta("hp",float(foe.get_meta("max_hp")))
 var before:float=foe.get_meta("hp")
 seed(seed_value)
 key(KEY_1)
 ok(w.cooldowns[0]>.6,"удар действительно вызван")
 if not is_instance_valid(foe) or foe.is_queued_for_deletion():return before
 return before-float(foe.get_meta("hp"))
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
