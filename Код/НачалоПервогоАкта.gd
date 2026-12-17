extends RefCounted

const VERSION=1
const SAVE_KEY=&"act_one_story"
const ENTRY_META=&"act_one_entry_pending"
const PROLOGUE=&"prologue_done"
const SHADOW_REPULSED=&"intro_shadow_repulsed"
const GATE_SEEN=&"gate_seen"
const SAFE_REST_KNOWN=&"safe_rest_known"
const BARN_CLUE=&"barn_clue_seen"
const BARN_REPORTED=&"barn_help_credited"
const BARN_BOARD=Vector3(-52.75,0,-158.38)
const STARTER_RECIPE="ranger_hood"
const STARTER_MADE=&"crafted_ranger_hood"
const FIRST_CRAFT=&"first_craft_done"
const CRYPT_SEEN=&"crypt_seen"
const CRYPT_ENTRY=&"m05_entry_resolved"
const CRYPT_ADMITTED=&"crypt_entered"
const CRYPT_GATE=&"crypt_gate_open"
const CRYPT_BOSS=&"boss_defeated"
const CRYPT_LORE=&"lore_previous_confirmed"
const TABLET_POINT=Vector3(4.5,-4,-62.25)
const TABLET_TEXT="Я тоже пришёл из-за края. Не верь долине, когда она спокоится"
const SEAL_KEYS={"Печать1":"crypt_seal_a","Печать2":"crypt_seal_b"}
const CRAFT_BOARD=Vector3(44.65,0,-160.9)
const BARN_THREAT=&"barn_threat_resolved"
const BARN_PAIR={&"MOB-01-A":"barn_wolf_a_defeated",&"MOB-01-B":"barn_wolf_b_defeated"}
const SHADOW_ID=&"MOB-P01"
const SHADOW_POINT=Vector3(0,0,-24)
const PRE_SHADOW=Vector3(0,0,-13)
const GATE_POINT=Vector3(35.9,0,-169)
const ALTAR_POINT=Vector3(42.4,0,-181.5)
const FONT=preload("res://Ресурсы игры/Интерфейс/Jost_700Bold.ttf")

var world
var state:Dictionary={}
var shadow:Node3D
var actor:AnimationPlayer
var silhouette:StandardMaterial3D
var telegraph:float=-1.
var altar:Node3D
var gate_sign:Label3D
var altar_sign:Label3D
var recipe_sign:Label3D
var recipe_board:Node3D
var story_crypt_portal:Node3D
var crypt_tablet:Node3D
var can_record=false
var notice:=""
var notice_until:=0

func setup(context):
 world=context
 var tree:SceneTree=world.get_tree()
 var source=tree.get_meta(SAVE_KEY,{})
 state=source.duplicate(true) if source is Dictionary else {}
 var format_version:=int(state.get("version",0))
 can_record=format_version<=VERSION and (tree.get_meta(ENTRY_META,false) or format_version>0)
 if tree.has_meta(ENTRY_META):tree.remove_meta(ENTRY_META)

func has_fact(key:StringName)->bool:
 return bool(state.get(String(key),false))

func stage()->String:
 if not has_fact(PROLOGUE):return "SC-P01"
 if not has_fact(SHADOW_REPULSED) or not has_fact(GATE_SEEN):return "M01"
 if not has_fact(SAFE_REST_KNOWN):return "M02"
 if not has_fact(BARN_THREAT):return "M03"
 if not has_fact(FIRST_CRAFT):return "M04"
 if not has_fact(CRYPT_ENTRY) or not has_fact(CRYPT_ADMITTED):return "M05"
 return "ACT_I_DONE" if has_fact(CRYPT_BOSS) and has_fact(CRYPT_LORE) else "M06"

func record(key:StringName)->bool:
 if not can_record or has_fact(key):return false
 if key not in [PROLOGUE,SHADOW_REPULSED,GATE_SEEN,SAFE_REST_KNOWN,BARN_CLUE,BARN_REPORTED]:return false
 if key!=PROLOGUE and not has_fact(PROLOGUE):return false
 if key==SAFE_REST_KNOWN and stage()!="M02":return false
 if key==BARN_CLUE and (not has_fact(SAFE_REST_KNOWN) or not at_barn_board()):return false
 if key==BARN_REPORTED and (not has_fact(BARN_THREAT) or not has_fact(SAFE_REST_KNOWN) or world.villagers.speaking!="N02"):return false
 var next:=state.duplicate(true)
 next["version"]=VERSION
 next[String(key)]=true
 return save_facts(next)

func save_facts(next:Dictionary)->bool:
 # Resolve ordered story conditions from independently witnessed facts only.
 if bool(next.get(String(SAFE_REST_KNOWN),false)) and bool(next.get(String(BARN_THREAT),false)) and bool(next.get(String(STARTER_MADE),false)):
  next[String(FIRST_CRAFT)]=true
 if bool(next.get(String(FIRST_CRAFT),false)) and bool(next.get(String(CRYPT_SEEN),false)):
  next[String(CRYPT_ENTRY)]=true
 var previous:=state
 state=next
 if not world.save_session():
  state=previous
  return false
 world.get_tree().set_meta(SAVE_KEY,next.duplicate(true))
 return true

func track_craft(id:String)->bool:
 return can_record and has_fact(PROLOGUE) and id==STARTER_RECIPE and not has_fact(STARTER_MADE)

func crafted(id:String)->bool:
 if not track_craft(id):return true
 var next:=state.duplicate(true)
 next["version"]=VERSION
 next[String(STARTER_MADE)]=true
 return save_facts(next)

func bind_crypt(node:Node3D)->void:
 story_crypt_portal=node

func see_story_crypt()->void:
 if not can_record or world.crypt or world.mine.floor_id!=0 or not has_fact(PROLOGUE) or has_fact(CRYPT_SEEN):return
 if not is_instance_valid(story_crypt_portal) or story_crypt_portal.is_queued_for_deletion():return
 if world.hero.position.distance_to(story_crypt_portal.position)>=5.:return
 var next:=state.duplicate(true)
 next["version"]=VERSION
 next[String(CRYPT_SEEN)]=true
 save_facts(next)

func admit_crypt():
 if not can_record or not world.crypt or world.mine.floor_id!=0 or not has_fact(CRYPT_ENTRY) or has_fact(CRYPT_ADMITTED):return
 if not world.hero.is_on_floor():return
 var next:=state.duplicate(true)
 next[String(CRYPT_ADMITTED)]=true
 save_facts(next)

func stored_seals()->Array:
 var won=[]
 for label:String in SEAL_KEYS:
  if has_fact(StringName(SEAL_KEYS[label])):won.append(label)
 return won

func activate_seal(label:String)->bool:
 if not world.crypt or world.mine.floor_id!=0 or not SEAL_KEYS.has(label):return false
 var key:String=SEAL_KEYS[label]
 if has_fact(StringName(key)):return false
 # Existing legacy characters keep the functional puzzle without inventing prologue facts.
 if int(state.get("version",0))>VERSION:return false
 var next:=state.duplicate(true)
 next[key]=true
 if bool(next.get(SEAL_KEYS["Печать1"],false)) and bool(next.get(SEAL_KEYS["Печать2"],false)):
  next[String(CRYPT_GATE)]=true
 return save_facts(next)

func is_story_boss(mark:Node3D)->bool:
 return world.crypt and world.mine.floor_id==0 and is_instance_valid(mark) and mark==world.terrain.get_node_or_null("Склеп/Босс")

func should_record_boss(mark:Node3D)->bool:
 return is_story_boss(mark) and mark in world.enemies and not has_fact(CRYPT_BOSS) and int(state.get("version",0))<=VERSION and world.terrain.gate_open and stored_seals().size()==2 and float(mark.get_meta("hp",1.))<=0.

func record_boss(mark:Node3D)->bool:
 if not should_record_boss(mark):return false
 var next:=state.duplicate(true)
 next[String(CRYPT_BOSS)]=true
 return save_facts(next)

func setup_tablet():
 if is_instance_valid(crypt_tablet):return
 var room=world.terrain.get_node_or_null("Склеп")
 if not is_instance_valid(room):return
 crypt_tablet=preload("res://Ресурсы игры/graveyard/altar-stone.glb").instantiate()
 crypt_tablet.name="ПлитаПоследнегоЗала"
 room.add_child(crypt_tablet)
 crypt_tablet.position=TABLET_POINT
 crypt_tablet.rotation.y=-.12
 crypt_tablet.scale=Vector3(.68,.70,.68)

func at_crypt_tablet()->bool:
 if not world.crypt or world.mine.floor_id!=0 or not is_instance_valid(crypt_tablet):return false
 if world.hero.position.distance_to(TABLET_POINT)>2.25 or not world.terrain.sight(TABLET_POINT):return false
 return world.clear_segment(Vector2(world.hero.position.x,world.hero.position.z),Vector2(TABLET_POINT.x,TABLET_POINT.z))

func crypt_tablet_prompt(key:String)->String:
 if not at_crypt_tablet():return ""
 if not (has_fact(CRYPT_BOSS) and has_fact(CRYPT_ADMITTED)):return "Старая плита"
 return "%s · Перечитать надпись" % key if has_fact(CRYPT_LORE) else "%s · Осмотреть плиту" % key

func read_crypt_tablet()->bool:
 if not can_record or not has_fact(CRYPT_BOSS) or not has_fact(CRYPT_ADMITTED) or not world.panel.mode.is_empty() or not at_crypt_tablet():return false
 if not has_fact(CRYPT_LORE):
  var next:=state.duplicate(true)
  next[String(CRYPT_LORE)]=true
  if not save_facts(next):return true
 world.path.clear()
 world.command_goal=Vector3.INF
 world.stop_timer=0.
 world.chase=false
 world.target=null
 world.dash_time=0.
 world.hero.velocity=Vector3.ZERO
 var ui=world.panel
 ui.aim=false
 ui.open_page("crypt_tablet","След на камне",564,665,792,237)
 var sheet=ui.window
 sheet.add_theme_stylebox_override("panel",preload("res://Код/СумкаТема.gd").slot(792,237,Color("8582a5"),0))
 var line:Label=ui.bag_label(sheet,"«"+TABLET_TEXT+"»",36,72,716,91,26)
 line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 ui.bag_btn(sheet,"Закрыть",532,173,222,47,ui.close,22)
 return true

func at_craft_board()->bool:
 if not has_fact(SAFE_REST_KNOWN) or distance_to(CRAFT_BOARD)>2.35:return false
 var point=ground(CRAFT_BOARD)
 var eye:Vector3=world.hero.position+Vector3.UP*1.17
 return world.visible_from(eye,point)

func show_starter_recipe():
 var ui=world.panel
 ui.aim=false
 world.path.clear()
 world.command_goal=Vector3.INF
 world.stop_timer=0.
 world.chase=false
 world.target=null
 world.dash_time=0.
 world.hero.velocity=Vector3.ZERO
 ui.craft_recipe_index=starter_recipe_index()
 ui.crafting(true)

func starter_recipe_index()->int:
 return preload("res://Код/Гардероб.gd").IDS.find(STARTER_RECIPE)

func ground(p:Vector3)->Vector3:
 return Vector3(p.x,world.terrain.ground_y(p.x,p.z),p.z)

func distance_to(p:Vector3)->float:
 return Vector2(world.hero.position.x-p.x,world.hero.position.z-p.z).length()

func at_altar()->bool:
 return is_instance_valid(altar) and distance_to(ALTAR_POINT)<=2.9 and world.visible_from(world.hero.position+Vector3.UP*1.2,altar.position)

func checkpoint(fallback:Vector3)->Vector3:
 if is_instance_valid(shadow) and distance_to(SHADOW_POINT)<=7. and not has_fact(SHADOW_REPULSED):
  return ground(PRE_SHADOW)+Vector3.UP*.02
 return fallback

func add_sign(title:String,p:Vector3)->Label3D:
 var sign=Label3D.new()
 sign.text=title
 sign.font=FONT
 sign.font_size=24
 sign.outline_size=8
 sign.modulate=Color("f1ddb3")
 sign.outline_modulate=Color("160e0b")
 sign.pixel_size=.008
 sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 world.add_child(sign)
 sign.position=p
 return sign

func tick(dt:float):
 if world.crypt:
  if world.mine.floor_id==0:setup_tablet()
  admit_crypt()
  return
 if not can_record:return
 if not has_fact(PROLOGUE):
  if not world.hero.is_on_floor():return
  # The existing interactive world is the handoff; no unlock from a menu/cutscene.
  if not record(PROLOGUE):return
 if not is_instance_valid(gate_sign):
  gate_sign=add_sign("Глухоброд",ground(GATE_POINT)+Vector3.UP*2.35)
 if not is_instance_valid(altar):
  altar=preload("res://Ресурсы игры/graveyard/altar-stone.glb").instantiate()
  altar.name="АлтарьЭйны"
  world.add_child(altar)
  altar.position=ground(ALTAR_POINT)
  altar_sign=add_sign("Алтарь Эйны",altar.position+Vector3.UP*1.85)
 gate_sign.visible=distance_to(GATE_POINT)<23.
 altar_sign.visible=distance_to(ALTAR_POINT)<13.
 if not has_fact(GATE_SEEN) and distance_to(GATE_POINT)<=5.5 and world.visible_from(world.hero.position+Vector3.UP*1.2,ground(GATE_POINT)):
  record(GATE_SEEN)
 if not has_fact(SHADOW_REPULSED) and distance_to(SHADOW_POINT)<12. and not is_instance_valid(shadow):
  spawn_shadow()
 if is_instance_valid(shadow):advance_shadow(dt)
 see_story_crypt()
 if has_fact(SAFE_REST_KNOWN) and distance_to(CRAFT_BOARD)<14. and not is_instance_valid(recipe_sign):
  recipe_board=preload("res://Ресурсы игры/nature/sign.glb").instantiate()
  recipe_board.name="ДощечкаКузницы"
  world.add_child(recipe_board)
  recipe_board.position=ground(CRAFT_BOARD)
  recipe_board.rotation.y=1.570796
  recipe_board.scale=Vector3.ONE*.85
  recipe_sign=add_sign("Дощечка с образцом",recipe_board.position+Vector3.UP*1.42)
 if is_instance_valid(recipe_sign):recipe_sign.visible=distance_to(CRAFT_BOARD)<8.

func spawn_shadow():
 shadow=Node3D.new()
 shadow.name="ТеньУКорней"
 shadow.set_meta("encounter_id",SHADOW_ID)
 shadow.set_meta("hp",1.)
 world.add_child(shadow)
 shadow.position=ground(SHADOW_POINT)
 var body=preload("res://Ресурсы игры/Долина/Male.gltf").instantiate()
 shadow.add_child(body)
 silhouette=StandardMaterial3D.new()
 silhouette.albedo_color=Color("181321")
 silhouette.roughness=1.
 silhouette.emission_enabled=true
 silhouette.emission=Color("39324d")
 silhouette.emission_energy_multiplier=.42
 for mesh in body.find_children("*","MeshInstance3D",true,false):
  mesh.material_override=silhouette
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var motions=body.find_children("*","AnimationPlayer",true,false)
 if not motions.is_empty():
  actor=motions[0]
  world.play(actor,"idle")
 world.enemies.append(shadow)

func advance_shadow(dt:float):
 var apart=shadow.position.distance_to(world.hero.position)
 shadow.visible=apart<17.
 if apart>17.:
  shadow.position=ground(SHADOW_POINT)
  telegraph=-1.
  return
 shadow.rotation.y=atan2(world.hero.position.x-shadow.position.x,world.hero.position.z-shadow.position.z)
 if telegraph>=0.:
  telegraph-=dt
  silhouette.emission_energy_multiplier=1.15
  if telegraph<=0.:
   if apart<1.8 and world.hp>8.:world.take_hit({"physical":4.})
   telegraph=-1.35
  return
 silhouette.emission_energy_multiplier=.42
 if telegraph< -1.:
  telegraph=minf(-1.,telegraph+dt)
  return
 if apart<1.65:
  telegraph=.68
  return
 if apart>7. or distance_to(SHADOW_POINT)>10.:
  if is_instance_valid(actor):world.play(actor,"idle")
  return
 var move:Vector3=shadow.position.move_toward(world.hero.position,dt*1.35)
 if world.clear_segment(Vector2(shadow.position.x,shadow.position.z),Vector2(move.x,move.z)):
  shadow.position=ground(move)
  if is_instance_valid(actor):world.play(actor,"walk")

func is_shadow(node)->bool:
 return is_instance_valid(node) and node==shadow and node.get_meta("encounter_id",&"")==SHADOW_ID

func repulse(node)->bool:
 if not is_shadow(node):return false
 # Only called from the authoritative positive hit in the existing combat path.
 if not record(SHADOW_REPULSED):
  node.set_meta("hp",1.)
  return true
 world.enemies.erase(node)
 node.queue_free()
 shadow=null
 return true

# A native combat death, not dialogue, inventory, a generic wolf's name or position.
func barn_member(node:Node3D)->bool:
 return not world.crypt and can_record and BARN_PAIR.has(node.get_meta("encounter_id",&""))

func barn_member_defeated(node:Node3D)->bool:
 return barn_member(node) and has_fact(StringName(BARN_PAIR[node.get_meta("encounter_id")]))

func resolve_barn_member(node:Node3D)->bool:
 if not barn_member(node) or not has_fact(PROLOGUE):return false
 if barn_member_defeated(node):return true
 var next:=state.duplicate(true)
 next["version"]=VERSION
 next[BARN_PAIR[node.get_meta("encounter_id")]]=true
 var complete:=true
 for flag:String in BARN_PAIR.values():
  complete=complete and bool(next.get(flag,false))
 if complete:next[String(BARN_THREAT)]=true
 var previous_progress=[world.xp,world.level,world.points,world.skill_points,world.hp,world.mp]
 world.earn(24)
 if not save_facts(next):
  world.xp=previous_progress[0]
  world.level=previous_progress[1]
  world.points=previous_progress[2]
  world.skill_points=previous_progress[3]
  world.hp=previous_progress[4]
  world.mp=previous_progress[5]
  node.set_meta("hp",1.)
  notice="Не удалось сохранить результат боя"
  notice_until=Time.get_ticks_msec()+3300
  return true
 if complete and has_fact(SAFE_REST_KNOWN):
  notice="Доски с той стороны · Тропа снова безопасна"
  notice_until=Time.get_ticks_msec()+4000
 return true

func at_barn_board()->bool:
 if distance_to(BARN_BOARD)>2.35:return false
 var point=ground(BARN_BOARD)
 var eye:Vector3=world.hero.position+Vector3.UP*1.17
 return world.visible_from(eye,point)

func inspect_barn()->bool:
 if not world.panel.mode.is_empty() or not has_fact(SAFE_REST_KNOWN) or not at_barn_board():return false
 var already:=has_fact(BARN_CLUE)
 if not already and not record(BARN_CLUE):
  notice="Не удалось сохранить осмотр"
  notice_until=Time.get_ticks_msec()+3300
  return true
 world.path.clear()
 world.command_goal=Vector3.INF
 world.stop_timer=0.
 world.chase=false
 world.target=null
 world.dash_time=0.
 world.hero.velocity=Vector3.ZERO
 var ui=world.panel
 ui.aim=false
 ui.open_page("barn_evidence","Доска у амбара",564,665,792,237)
 var sheet=ui.window
 sheet.add_theme_stylebox_override("panel",preload("res://Код/СумкаТема.gd").slot(792,237,Color("8582a5"),0))
 var line:Label=ui.bag_label(sheet,"Нижняя доска выгнута наружу. В щели застряла шерсть. Следы тянутся к лесу, но кто выломал доску, по ним не скажешь.",36,72,716,91,26)
 line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 ui.bag_btn(sheet,"Закрыть",532,173,222,47,ui.close,22)
 return true

func torven_line()->String:
 if not can_record:return "Я отвечаю за тех, кто за воротами. Про тех, кто под корнями, не спрашивай."
 if not has_fact(SAFE_REST_KNOWN):return "На крыльце до сих пор отметка разлива. Дойдёшь до неё, увидишь камни у тропы."
 if has_fact(BARN_REPORTED):return "Значит, дорога свободна. Большего я от тебя не слышал."
 if has_fact(BARN_THREAT):return "Ты с западного тракта? Как там у амбара?"
 if has_fact(BARN_CLUE):return "К опушке, говоришь? Если увидишь стаю, не веди её к воротам."
 return "Цепь на месте. А вот нижнюю доску изнутри вывернуло. Посмотри, куда тянется шерсть."

func can_report_barn()->bool:
 return can_record and has_fact(SAFE_REST_KNOWN) and has_fact(BARN_THREAT) and not has_fact(BARN_REPORTED)

func report_barn(line:Label,report:Button):
 if not can_report_barn() or world.panel.mode!="npc" or world.villagers.speaking!="N02":return
 if record(BARN_REPORTED):
  line.text=torven_line()
  report.hide()
 else:line.text="Не удалось сохранить доклад. Попробуй ещё раз."

func interact()->bool:
 if can_record and not world.crypt and inspect_barn():return true
 if can_record and not world.crypt and world.panel.mode.is_empty() and at_craft_board():
  show_starter_recipe()
  return true
 if not can_record or world.crypt or stage() not in ["M02","M03","M04","M05","M06","ACT_I_DONE"] or not at_altar():return false
 var saved:=false
 if not has_fact(SAFE_REST_KNOWN):saved=record(SAFE_REST_KNOWN)
 else:saved=world.save_session()
 notice="Алтарь Эйны · Игра сохранена" if saved else "Не удалось сохранить игру"
 notice_until=Time.get_ticks_msec()+3300
 return true

func prompt(interact_key:String)->String:
 if not can_record or world.crypt or not has_fact(PROLOGUE):return ""
 if has_fact(SAFE_REST_KNOWN) and at_barn_board():return "%s · Осмотреть доску у амбара"%interact_key
 if at_craft_board():return "%s · Посмотреть образец у кузницы"%interact_key
 if notice_until>Time.get_ticks_msec():return notice
 if stage()=="M01":
  if not has_fact(SHADOW_REPULSED):
   if distance_to(SHADOW_POINT)<15.:return "По следу воды · ПКМ по тени у корней"
   if has_fact(GATE_SEEN):return "По следу воды · Вернись к ясеню по той же тропе"
   return "По следу воды · Спустись по тропе к тени"
  return "По следу воды · Иди по тропе к Глухоброду"
 if stage()=="M02":
  if at_altar():return "%s · Сохраниться у алтаря Эйны"%interact_key
  return "Место у печи · Найди алтарь Эйны за входом"
 if at_altar():return "%s · Сохраниться у алтаря Эйны"%interact_key
 if stage()=="M03":
  return "Доски с той стороны · Следы ведут к Волчьей кромке" if has_fact(BARN_CLUE) else "Доски с той стороны · Амбар у западного тракта"
 if stage()=="M04":
  return "Вещь из своих рук · Сделай капюшон следопыта из волокна"
 if stage()=="ACT_I_DONE":return "Первый акт завершён · След на камне прочитан"
 if stage() in ["M05","M06"]:
  return "Под каменной межой · Вход в склеп найден" if has_fact(CRYPT_ENTRY) else "Под каменной межой · Найди Склеп Пустых Ниш"
 return ""
