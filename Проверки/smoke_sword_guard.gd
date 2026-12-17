extends SceneTree
const IDS=[84,118,119,132]
const NAMES=["Двойной темп · 01","Первый надрез · 01","Удар с разбега · 01","Долгая стойка · 05"]
var w
var errors:=0
func _initialize():run.call_deferred()
func expect(b:bool,t:String)->bool:
 print("WAVE ", "OK " if b else "FAIL ",t)
 if not b:errors+=1
 return b
func ticks(n:=2):
 for i in n:await physics_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless":return
 var p:=OS.get_environment("PROBE_SHOTS")
 if p.is_empty():return
 RenderingServer.force_draw()
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720) and image.save_png(p.path_join(name+".png"))==OK,"кадр 1280×720 "+name)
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
 if expect(c!=null,"UI "+t):mouse(c.get_global_rect().get_center())
 await ticks()
func card(id:int):
 var board:Control=w.panel.skill_board
 board.focus_node(id,false)
 await ticks()
 mouse(board.get_global_transform() * board.pos(id))
 await ticks()
 expect(w.panel.selected==id,"реальная карточка "+str(id))
func buy(id:int):
 await card(id)
 var old:int=w.skill_points
 var b:=seek(w.panel,"За очко")
 if not expect(b is Button and not b.disabled,"легальная кнопка покупки "+str(id)):return
 mouse(b.get_global_rect().get_center())
 await ticks()
 expect(w.learned_skill(id) and w.skill_points==old-1,"реальная покупка за 1 очко "+str(id))
func grow(lv:int):
 while w.level<lv:w.earn(w.next_xp())
func recruit_path(dest:int):
 for pass_id in 12:
  if w.learned_skill(dest):return
  if w.can_learn(dest):
   w.learn_skill(dest)
   return
  for id:int in w.Branches.NODE:
   if w.Branches.NODE[id][5]==1 and w.Branches.NODE[id][4]<=2 and w.can_learn(id):
    w.learn_skill(id)
func find_wolf(id:StringName)->Node3D:
 for mob in w.enemies:
  if is_instance_valid(mob) and mob.get_meta("encounter_id","")==id:return mob
 return null
func target_at(mob:Node3D,d:float):
 # Position fixture only. It uses a real enemy/skeleton/armour and the real skill input.
 w.hero.position=mob.position+Vector3(d,0.,0.)
 w.hero.velocity=Vector3.ZERO
 w.target=mob
 w.chase=false
 w.path.clear()
 mob.visible=true
func strike(mob:Node3D,health:float,d:=1.6)->float:
 mob.set_meta("hp",health)
 target_at(mob,d)
 seed(1235)
 key(KEY_1)
 return health-float(mob.get_meta("hp"))
func near(a:float,b:float)->bool:return absf(a-b)<.0001
func open_level():
 w.hero.position=w.story.ground(Vector3(-48.,0.,-163.))+Vector3.UP*.04
 w.hero.velocity=Vector3.ZERO
 await ticks(12)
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
 m.choice_controls["class"].select(2)
 m.choice_controls["class"].item_selected.emit(2)
 m.entry.text="Мечник: проверка дерева"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not expect("story" in w,"штатный вход в мир"):quit(92);return
 var counts:=[0,0,0,0,0,0]
 for id:int in w.Branches.NODE:
  if w.Branches.is_live(id) and not w.Branches.HYBRIDS.has(id):counts[w.Branches.NODE[id][5]]+=1
 expect(counts==([14,20,18,10,17,18] if expanded else [14,19,15,10,11,15]),"обычные по секторам "+str(counts))
 expect(84 in w.Branches.all_links(0) and 118 in w.Branches.all_links(84) and 119 in w.Branches.all_links(84) and 132 in w.Branches.all_links(94),"четыре старых ребра")
 key(KEY_TAB)
 await ticks()
 await card(84)
 await snap("01-node-84")
 if not expanded:
  expect(not w.can_learn(84),"базовая версия проектная")
  print("SWORD_GUARD_FAIL ",errors)
  quit(errors);return
 expect(not w.can_learn(84),"уровень 1 не подходит")
 key(KEY_TAB)
 await ticks()
 grow(16)
 var sp:int=w.skill_points
 w.sectors.erase(5)
 expect(not w.can_learn(84) and not w.learn_skill(84) and w.skill_points==sp,"без сектора нельзя купить, очки целы")
 w.award_book(w.PATH_BOOK,"qa_sword_sector")
 expect(w.unlock_sector(5) and w.bag.get(w.PATH_BOOK,0)==0,"реальная книга пути открывает сектор и расходуется")
 for id in [6,40]:
  expect(w.learned_skill(id) or w.learn_skill(id),"штатный предшественник Меча "+str(id))
 expect(w.tree_route().has(0),"Из Истока есть реальный связанный маршрут к 0 до покупки 84")
 expect(not w.can_learn(118) and not w.can_learn(119),"оба узла требуют 84")
 expect(not w.can_learn(132),"не открыт сектор Страж")
 w.award_book(w.PATH_BOOK,"qa_guard_sector")
 expect(w.unlock_sector(1),"открыт Страж")
 expect(not w.can_learn(132),"без прямого предшественника 94 нельзя")
 for id in [17,33,3,63,94]:
  expect(w.learned_skill(id) or w.learn_skill(id),"штатный предшественник Стража "+str(id))
 var previous_guard:float=w.branch_bonus("guard_time")
 expect(w.learned_skill(3) or w.learn_skill(3),"штатную стойку можно изучить")
 w.panel.assign[2]=3
 expect(w.panel.assign[0]==0 and w.panel.assign[1]==4,"выбраны реальные Удар и Рывок")
 key(KEY_TAB)
 await ticks()
 for i in IDS.size():
  await buy(IDS[i])
  expect(seek(w.panel,NAMES[i])!=null,"название оформленной карточки "+NAMES[i])
  await snap("learned-"+str(IDS[i]))
 key(KEY_TAB)
 await ticks()
 key(KEY_3)
 expect(near(w.guard_time,3.+previous_guard+.15),"реальная стойка дольше на 0,15 с")
 await open_level()
 var a:=find_wolf(&"MOB-01-A")
 var b:=find_wolf(&"MOB-01-B")
 if not expect(a!=null and b!=null,"живые волки Волчьей кромки"):quit(93);return
 # Keep enemies authentic; stop their own strikes while measuring controlled opportunities.
 a.set_meta("timer",999.)
 b.set_meta("timer",999.)
 var health:float=a.get_meta("max_hp")
 var ordinary:float=strike(a,health*.75)
 expect(ordinary>0.,"на 75% нанесён обычный урон "+str(ordinary))
 await ticks(45)
 var repeat:float=strike(a,health*.75)
 expect(repeat>ordinary,"второе попадание по тому же волку сильнее "+str(repeat))
 await ticks(45)
 var reset:float=strike(a,health*.75)
 expect(near(reset,ordinary),"третье попадание без бонуса")
 await ticks(45)
 var swap:float=strike(b,health*.75)
 expect(near(swap,ordinary),"новая цель не получает серию")
 await ticks(185)
 var opener:float=strike(a,health)
 expect(opener>ordinary,"надрез выше 75%, после разрыва серии")
 await ticks(45)
 var pair:float=strike(a,health)
 expect(near(pair,repeat),"надрез не повторился на том же волке до 8 с")
 await ticks(485)
 expect(near(strike(a,health),opener),"надрез вернулся после 8 с")
 await ticks(45)
 var origin:Vector3=w.hero.position
 key(KEY_2)
 expect(w.panel.aim,"штатный Рывок навёлся")
 mouse(w.cam.unproject_position(origin),MOUSE_BUTTON_LEFT)
 await ticks(2)
 expect(w.sword_dash_window<=0. and w.sword_dash_cd<=0.,"неподвижный/недопустимый Рывок не даёт окна")
 w.hero.position=w.story.ground(Vector3(-45.,0.,-163.))+Vector3.UP*.03
 w.hero.velocity=Vector3.ZERO
 w.target=null
 await ticks(8)
 var old:Vector3=w.hero.position
 key(KEY_2)
 mouse(w.cam.unproject_position(w.story.ground(old+Vector3(0.,0.,2.))),MOUSE_BUTTON_LEFT)
 await ticks(12)
 print("DASH ", old, " to ", w.hero.position, " window=",w.sword_dash_window, " cd=",w.sword_dash_cd," aim=",w.panel.aim," grounded=",w.hero.is_on_floor())
 expect(w.hero.position.distance_to(old)>.25 and near(w.skill_range(0),2.38),"реальное перемещение Рывком дало 2,38 м")
 var extended:=strike(a,health*.75,2.34)
 expect(extended>0. and near(w.skill_range(0),2.3),"удар с 2,34 м прошёл и потратил окно")
 await ticks(45)
 expect(near(strike(a,health*.75,2.34),0.),"с 2,34 м без окна урона нет")
 var after_points:int=w.skill_points
 key(KEY_ESCAPE)
 await ticks()
 await click(w,"В главное меню")
 await click(w,"Да")
 await ticks(12)
 m=current_scene
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(12)
 w=current_scene
 expect("story" in w and IDS.all(func(id):return w.learned_skill(id)) and w.skill_points==after_points,"Continue сохраняет все ID и цену")
 expect(w.sword_dash_window==0. and w.sword_repeat_target==null and near(w.skill_range(0),2.3),"окон боя в сохранении нет")
 print("SWORD_GUARD_FAIL ",errors)
 quit(errors)
