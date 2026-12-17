extends Node3D
const Wardrobe=preload("res://Код/Гардероб.gd")
const Profiles=preload("res://Код/Профили.gd")
const Branches=preload("res://Код/Ветви.gd")
const Battle=preload("res://Код/Бой.gd")
const Wildlife=preload("res://Код/Олень.gd")
const SwimPose=preload("res://Код/Плавание.gd")
const SWIM_SPEED:=2.40
var swimming:=false
var last_bank:=Vector3.INF
var water_deaths:=0
const FarPlanner=preload("res://Код/ДальнийМаршрут.gd")
const CAMERA_EDGE:=26.0
const CAMERA_WAIT_TILES:=29.0
var camera_unlocked:=false
var camera_mouse_seen:=false
var camera_wanted:=Vector2.ZERO
var camera_shown:=Vector2.ZERO
var camera_edge_seconds:=0.
var camera_direction:=Vector2.ZERO
var far_planner=FarPlanner.new()
var far_travel:=false
var far_waiting:=false
var far_route:Array[Vector2]=[]
var far_leg:=Vector3.INF
const AnimalBrain=preload("res://Код/ПоведениеЖивотных.gd")
var starter_actions=Profiles.Starter.new()
var story=preload("res://Код/НачалоПервогоАкта.gd").new()
var east_cart=preload("res://Код/СледЗаМостом.gd").new()
var villagers=preload("res://Код/Жители.gd").new()
var terrain=preload("res://Код/Земля.gd").new()
var sun
var hero=CharacterBody3D.new()
var cam=Camera3D.new()
var grid=AStarGrid2D.new()
var path=[]
var enemies=[]
var obstacles=[]
var target
var attrs=[0,0,0,0,0,0]
var points=5
var skill_points=2
var mastery=false
var class_id="knight"
const Accessories=preload("res://Код/Аксессуары.gd")
var equipment:Dictionary={}
var hero_model:Node3D
func avatar_look()->Dictionary:
 var look:Dictionary=get_tree().get_meta("look",{}).duplicate()
 look["equipped"]=equipment
 return look
var expanded_source:Array=[]
var expanded_cache:Dictionary={}
func branch_bonus(stat:String)->float:
 if expanded_source!=learned:
  expanded_source=learned.duplicate()
  expanded_cache=Branches.EXPANSION.totals(learned)
 return expanded_cache.get(stat,0.)
func skill_mana_cost(id:int)->float:
 var base:=float(Profiles.MANA[id])
 return maxf(1.,base*(1.-branch_bonus("spell_saving"))) if id in [1,5] else base
func skill_cooldown(id:int)->float:
 return maxf(4.,Profiles.COOLDOWN[id]-branch_bonus("guard_cooldown")) if id==3 else float(Profiles.COOLDOWN[id])
func skill_range(id:int)->float:
 if id==1:return Profiles.RANGE[id]+branch_bonus("spell_range")
 if id==0 and weapon_id in ["sword","blade"] and sword_dash_window>0.:
  return Profiles.RANGE[id]+branch_bonus("sword_dash_reach")
 return Profiles.RANGE[id]

func talent_bonus(i:int)->int:
 var n:int=0
 for id in learned:
  if id>=6 and Branches.NODE.has(id) and Branches.NODE[id][2]==i:n+=Branches.bonus(id)
 return n
func total_attr(i:int)->int:
 return attrs[i]+(talent_bonus(i) if i<5 else 0)
func armor_value(extra:int=0)->float:return (total_attr(3)+extra)*1.5+Wardrobe.protection(equipment)+talent_bonus(7)+branch_bonus("armor")
func walking_speed(extra:int=0)->float:return 4.+(total_attr(4)+extra)*.2
func apply_attributes(delta:Array)->bool:
 if delta.size()!=attrs.size():return false
 var spent:=0
 for value in delta:
  if not value is int or value<0:return false
  spent+=value
 if spent<=0 or spent>points:return false
 for i in attrs.size():attrs[i]+=delta[i]
 points-=spent
 save_session()
 return true
var bag_capacity=preload("res://Код/ВместимостьСумки.gd").new()

func inventory_capacity()->int:
 return bag_capacity.capacity(equipment)

func carried_stacks()->Dictionary:
 return bag_capacity.counts(bag,bottles,equipment,weapon_id)

func can_receive_items(deltas:Dictionary)->bool:
 return bag_capacity.accepts(bag,bottles,equipment,weapon_id,deltas)

func report_full_bag()->void:
 book_notice="Нет свободной ячейки в сумке"
 book_until=Time.get_ticks_msec()+3000

func equip_capacity_item(id:String)->bool:
 var entry:Dictionary=bag_capacity.providers.get(id,{})
 if entry.is_empty() or bag.get(id,0)<1:return false
 var slot:String=entry.get("slot","")
 if slot.is_empty():return false
 var next:=equipment.duplicate()
 if next.get(slot,"")==id:next.erase(slot)
 else:next[slot]=id
 if not bag_capacity.can_change_worn(bag,bottles,equipment,weapon_id,next,weapon_id):
  report_full_bag()
  return false
 var previous:=equipment
 equipment=next
 if save_session():return true
 equipment=previous
 return false

func craft_cost(id:String)->Dictionary:
 if id==bag_capacity.Backpack.ID:return bag_capacity.Backpack.RECIPE
 if Profiles.WEAPON_RECIPES.has(id):return Profiles.WEAPON_RECIPES[id]
 var i:=Wardrobe.IDS.find(id)
 return Wardrobe.COST[i] if i>=0 else {}
func has_craft_materials(id:String)->bool:
 var cost:=craft_cost(id)
 return not cost.is_empty() and cost.keys().all(func(resource):return bag.get(resource,0)>=cost[resource])

func can_craft(id:String)->bool:
 if not has_craft_materials(id):return false
 var cost:=craft_cost(id)
 var deltas:Dictionary={}
 for resource in cost:deltas[resource]=-int(cost[resource])
 deltas[id]=deltas.get(id,0)+1
 return can_receive_items(deltas)
func craft_item(id:String)->bool:
 if not can_craft(id):return false
 var cost:=craft_cost(id)
 var must_save:bool=id==bag_capacity.Backpack.ID
 var previous_bag:Dictionary=bag.duplicate() if story.track_craft(id) or must_save else {}
 for resource in cost:bag[resource]-=cost[resource]
 bag[id]=bag.get(id,0)+1
 if not story.crafted(id):
  bag=previous_bag
  return false
 if must_save and not save_session():
  bag=previous_bag
  return false
 if Profiles.WEAPON_RECIPES.has(id):save_session()
 return true
func equip_accessory(id:String)->bool:
 if not Accessories.contains(id) or bag.get(id,0)<1:return false
 var next:=equipment.duplicate()
 var worn:String=Accessories.worn_slot(equipment,id)
 if not worn.is_empty():
  next.erase(worn)
 else:
  var slot:String=Accessories.free_slot(equipment)
  if slot.is_empty():return false
  next[slot]=id
 if not bag_capacity.can_change_worn(bag,bottles,equipment,weapon_id,next,weapon_id):
  report_full_bag()
  return false
 equipment=next
 save_session()
 return true

func equip_item(id:String)->bool:
 var i=Wardrobe.IDS.find(id)
 if i<0 or bag.get(id,0)<1:return false
 var slot=Wardrobe.SLOTS[i]
 var next:=equipment.duplicate()
 if next.get(slot,"")==id:next.erase(slot)
 else:next[slot]=id
 if not bag_capacity.can_change_worn(bag,bottles,equipment,weapon_id,next,weapon_id):
  report_full_bag()
  return false
 equipment=next
 Wardrobe.apply(hero_model,get_tree().get_meta("model","Male")=="Female",equipment,avatar_look().get("clothes",{}))
 return true
var learned:Array=[]
var cooldowns=[0.,0.,0.,0.,0.,0.]
var startup=[]
var dash_time=0.
var guard_time=0.
var self_ward_hp:=0.
var self_ward_time:=0.
var self_ward_cd:=0.
var level=1
var xp=0
func next_xp():return 75+level*25+level*level*8
func earn(amount:int):
 xp+=maxi(0,amount)
 while xp>=next_xp():
  xp-=next_xp()
  level+=1
  points+=3
  skill_points+=1
  hp=max_hp()
  mp=max_mp()
func learned_skill(id:int):return id in learned
func targeted_spell(id:int):
 if id==Water.ID:return water
 if id==Air.ID:return air
 return null

func spell_for_node(id:int)->int:
 if id==Water.WATER_PATH:return Water.ID
 if id==Air.PATH:return Air.ID
 return -1

func spell_node(id:int)->int:
 if id==Water.ID:return Water.WATER_PATH
 if id==Air.ID:return Air.PATH
 return -1

func can_assign_skill(id:int)->bool:
 var spell=targeted_spell(id)
 if spell!=null:return spell.available(self)
 return id in Profiles.starter_ids() and learned_skill(id)

func slotted_cooldown(id:int)->float:
 var spell=targeted_spell(id)
 if spell!=null:return maxf(0.,spell.ready_at-spell.clock)
 if Profiles.Starter.DEFS.has(id):return starter_actions.timers.get(id,0.)
 return cooldowns[id] if id>=0 and id<cooldowns.size() else 0.

const PATH_BOOK="book_path"
const SKILL_BOOK="book_skill"
var sectors:Array=[]
const RUNE_SWORD=57
const SHIELD_SWORD=73
const RUNE_COUNTER=120
var rune_cd=0.
var shield_sword_cd=0.
var counter_ready=0.
# Scene-local combat windows, never serialized or transferred between weapons.
var sword_clock:=0.
var sword_correction_until:=0.
var sword_correction_ready_at:=0.
var sword_repeat_target:Node3D
var sword_repeat_until:=0.
var sword_dash_pending:=false
var sword_dash_window:=0.
var sword_dash_cd:=0.
var route_cache:Dictionary={}
var route_source:Array=[]
var route_sectors:Array=[]
func starting_sector()->int:
 return {"knight":1,"mage":0,"swordsman":5}.get(class_id,1)
func restore_sectors(saved:Array):
 sectors=[starting_sector()]
 if saved.size()>12 and saved[12] is Array:
  for i in saved[12]:
   if i is int and i>=0 and i<6 and i not in sectors:sectors.append(i)
 elif saved.size()>10 and saved[8] is Array:
  # Previous builds did not gate sectors: don't lock a route already purchased.
  for id in saved[8]:
   if id>=6 and Branches.NODE.has(id):
    var i=Branches.NODE[id][5]
    if i not in sectors:sectors.append(i)
func can_open_sector(i:int)->bool:
 return i>=0 and i<6 and i not in sectors and bag.get(PATH_BOOK,0)>0
func unlock_sector(i:int)->bool:
 if not can_open_sector(i):return false
 bag[PATH_BOOK]-=1
 sectors.append(i)
 save_session()
 return true
var book_notice=""
var book_until=0
func award_book(id:String,source:String)->bool:
 if id not in [PATH_BOOK,SKILL_BOOK]:return false
 var key="_tome_"+source
 if bag.get(key,0)>0:return false
 bag[key]=1
 bag[id]=bag.get(id,0)+1
 book_notice="Получено: "+("Книга пути" if id==PATH_BOOK else "Книга навыка")
 book_until=Time.get_ticks_msec()+3400
 return true
func tree_route()->Dictionary:
 if route_source==learned and route_sectors==sectors:return route_cache
 route_source=learned.duplicate()
 route_sectors=sectors.duplicate()
 route_cache={}
 var next:Array=[]
 for id in learned:
  if Branches.NODE.has(id) and Branches.NODE[id][4]==0 and Branches.NODE[id][5] in sectors:next.append(id)
 while not next.is_empty():
  var id:int=next.pop_back()
  if route_cache.has(id):continue
  route_cache[id]=true
  for near in Branches.all_links(id):
   if near in learned and not Branches.HYBRIDS.has(near) and Branches.NODE[near][5] in sectors and not route_cache.has(near):next.append(near)
 return route_cache
func branch_rank(i:int)->int:
 var n=0
 for id in tree_route():
  if Branches.NODE[id][5]==i:n+=1
 return n
func meets_hybrid(id:int)->bool:
 var h=Branches.HYBRIDS.get(id,{})
 if h.is_empty() or level<h.level:return false
 var ranks:Array=h.get("ranks",[])
 for i in h.sectors.size():
  var c:int=h.sectors[i]
  var need:int=ranks[i] if i<ranks.size() else h.get("count",1)
  if c not in sectors or branch_rank(c)<need:return false
 for previous in h.get("requires",[]):
  if not learned_skill(previous):return false
 var route=tree_route()
 for node_id in h.anchors:
  if not route.has(node_id):return false
 return true
func can_reach_skill(id:int)->bool:
 if not Branches.is_live(id) or learned_skill(id):return false
 if Branches.HYBRIDS.has(id):return meets_hybrid(id)
 if not Branches.NODE[id][5] in sectors:return false
 if Branches.EXPANSION.NODE.has(id):
  var entry:Array=Branches.EXPANSION.NODE[id]
  return level>=entry[1] and tree_route().has(entry[0])
 if id==2 and not learned_skill(0):return false
 if Branches.NODE[id][4]==0:return true
 var route=tree_route()
 for near in Branches.all_links(id):
  if route.has(near):return true
 return false
func skill_cost(id:int)->int:
 return Branches.HYBRIDS.get(id,{}).get("cost",1)
func can_learn(id:int)->bool:
 return skill_points>=skill_cost(id) and can_reach_skill(id)
func can_read_skill(id:int)->bool:
 return bag.get(SKILL_BOOK,0)>0 and can_reach_skill(id)
func learn_skill(id:int,with_book:=false)->bool:
 if with_book:
  if not can_read_skill(id):return false
  bag[SKILL_BOOK]-=1
 else:
  if not can_learn(id):return false
  skill_points-=skill_cost(id)
 learned.append(id)
 mastery=learned_skill(2)
 save_session()
 return true
func skill_damage(id:int,extra:Array=[])->float:
 if id not in [0,1]:return 0.
 if id==0 and ranged_weapon.active():return Battle.strike(attack_stats(id,extra),{"hp":100000.},{"physical":ranged_weapon.KINDS[weapon_id].base+branch_bonus("bow_damage" if weapon_id=="bow" else "spear_damage")},{"sure":true},0.,1.)
 return Battle.strike(attack_stats(id,extra),{"hp":100000.},Battle.skills[id],{"sure":true},0.,1.)
func attack_stats(id:int,extra:Array=[])->Dictionary:
 var item:Dictionary=Profiles.WEAPONS.get(weapon_id,{})
 var added:Array=extra if extra.size()==attrs.size() else [0,0,0,0,0,0]
 var sword:bool=id==0 and weapon_id in ["sword","blade"]
 var crit:=(branch_bonus("sword_crit") if sword else 0.)+0.05+(total_attr(1)+int(added[1]))*.005+(total_attr(5)+int(added[5]))*.0025+float(item.get("crit",0.))+.01*talent_bonus(8)
 return {"crit":clampf(crit,0.,.6),"mastery":1.1 if mastery and id==0 else 1.,"weapon":{"physical":item.get("physical",0.)+total_attr(0)+added[0]+(total_attr(1)+added[1])*.5+talent_bonus(10)+(branch_bonus("sword_damage") if sword else 0.),"fire":item.get("fire",0.)+(total_attr(2)+added[2])*2.+talent_bonus(9)}}
func take_hit(damage:Dictionary):
 var patient={"hp":hp,"physical":armor_value(),"absorb":self_ward_hp}
 if guard_time>0. and damage.size()==1 and damage.has("physical"):
  patient.reduction=.45
 var before=hp
 Battle.strike({},patient,damage)
 hp=patient.hp
 self_ward_hp=patient.absorb
 if hp<before and guard_time>0. and damage.has("physical") and learned_skill(SHIELD_SWORD) and shield_sword_cd<=0.:
  counter_ready=3.
var hunger=10.
var fatigue=0.
func max_hp(extra:int=0):return 100+(total_attr(3)+extra)*10+talent_bonus(5)
func max_mp(extra:int=0):return 60+(total_attr(2)+extra)*6+talent_bonus(6)+int(branch_bonus("mana_reserve"))
var hp=100.
var mp=60.
var cd=0.
var hud=Label.new()
const OLD_CRYPT_RETURN=Vector2(-163.,-243.)
const CRYPT_RETURN=Vector3(-163.97,0.,-243.34)
var portal:Vector3
var crypt=false
var mine=preload("res://Код/СтараяШтольня.gd").new()
var anim
var settlements={}
func _ready():
 mine.setup(self)
 crypt=mine.floor_id>0 or get_tree().get_meta("crypt",false)
 equipment=get_tree().get_meta("equipment",{}).duplicate()
 class_id=get_tree().get_meta("class_id","knight")
 attrs=Profiles.stats(class_id)
 startup=Profiles.start_ids(get_tree().get_meta("starter",[]))
 learned=Profiles.known(class_id) if startup.is_empty() else startup.duplicate()
 if class_id=="swordsman" and 2 not in learned:learned.append(2)
 mastery=learned_skill(2)
 var starting_weapon:String=Profiles.START_WEAPONS[Profiles.index(class_id)]
 var saved_state:Array=get_tree().get_meta("progress",[])
 restore_sectors(saved_state)
 bag=get_tree().get_meta("bag",bag).duplicate()
 if saved_state.size()<12:
  bag[starting_weapon]=maxi(1,bag.get(starting_weapon,0))
 var load_weapon:String=saved_state[11] if saved_state.size()>=12 else ("" if saved_state.size()>4 and not saved_state[4] else starting_weapon)
 bottles=get_tree().get_meta("bottles",4)
 hp=get_tree().get_meta("hp",max_hp())
 mp=get_tree().get_meta("mp",max_mp())
 add_child(villagers)
 villagers.setup(self)
 terrain.crypt=crypt
 if mine.floor_id>0:terrain.mine=mine
 story.setup(self)
 add_child(terrain)
 var start=Vector3(0,0,11) if crypt else (CRYPT_RETURN if get_tree().get_meta("return",false) else Vector3.ZERO)
 if mine.floor_id>0:start=mine.LEVELS[mine.floor_id].start
 if (not crypt or mine.floor_id>0) and get_tree().has_meta("checkpoint"):
  start=get_tree().get_meta("checkpoint")
  get_tree().remove_meta("checkpoint")
  # Accept pre-fix story-crypt saves; do not move arbitrary surface or mine checkpoints.
  if not crypt and mine.floor_id==0 and get_tree().get_meta("return",false) and Vector2(start.x,start.z)==OLD_CRYPT_RETURN:
   start=CRYPT_RETURN
 if crypt and mine.floor_id==0:restore_crypt_seals()
 if mine.floor_id>0 and not terrain.tiles.has(cell(start)):start=mine.LEVELS[mine.floor_id].start
 if not crypt:start=terrain.safe_walk_start(start)
 terrain.update(start)
 if not crypt:mine.surface(terrain)
 sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-53,-32,0)
 sun.shadow_enabled=get_tree().get_meta("shadows",true)
 sun.directional_shadow_max_distance=36
 sun.light_energy=.45 if crypt else .78
 add_child(sun)
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color(.62,.67,.78)
 env.ambient_light_energy=.39
 cam.environment=env
 add_child(cam)
 cam.far=get_tree().get_meta("range",85)
 if not crypt:
  cam.projection=Camera3D.PROJECTION_ORTHOGONAL
  cam.size=25.
 portal=Vector3(0,0,13) if crypt else Vector3(-167,terrain.ground_y(-167,-246),-246)
 if mine.floor_id>0:portal=Vector3.INF
 if crypt:
  cam.fov=43
  var lamp=OmniLight3D.new()
  lamp.omni_range=8.
  lamp.light_energy=1.5
  lamp.light_color=Color("ffce91")
  hero.add_child(lamp)
  lamp.position.y=2.
  sun.light_energy=.11
  env.ambient_light_energy=.16
  env.background_mode=Environment.BG_COLOR
  env.background_color=Color("090b10")
 add_child(hero)
 if not crypt:start.y=terrain.ground_y(start.x,start.z)+.02
 hero.position=start
 last_bank=start
 water_deaths=int(get_tree().get_meta("water_deaths",0))
 var c=CollisionShape3D.new()
 c.shape=CapsuleShape3D.new()
 c.shape.height=1.7
 c.shape.radius=.34
 c.position.y=.86
 hero.add_child(c)
 hero.floor_snap_length=.35
 anim=dress(hero,get_tree().get_meta("model","Male"))
 set_weapon(load_weapon)
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.position=Vector2(750,820)
 hud.size=Vector2(420,32)
 hud.horizontal_alignment=1
 hud.add_theme_constant_override("outline_size",7)
 panel=preload("res://Код/Панель.gd").new()
 panel.world=self
 layer.add_child(panel)
 if get_tree().has_meta("progress"):
  var state=get_tree().get_meta("progress")
  var stored_attrs=state[0]
  if stored_attrs is Array:
   for i in mini(attrs.size(),stored_attrs.size()):attrs[i]=int(stored_attrs[i])
  points=state[1]
  skill_points=state[2]
  mastery=state[3]
  if state.size()>=11:
   learned=state[8]
   xp=state[9]
   level=state[10]
  elif mastery and not 2 in learned:learned.append(2)
  panel.assign=state[5].duplicate()
  for i in panel.assign.size():
   if not can_assign_skill(panel.assign[i]):panel.assign[i]=-1
  panel.update_slots()
  hunger=state[6]
  fatigue=state[7]
 follow()
 east_cart.setup(self)
 if get_tree().has_meta("mine_transition"):
  get_tree().remove_meta("mine_transition")
  save_session()

func location_title()->String:
 if mine.floor_id>0:return mine.title()
 return "Склеп Пустых Ниш" if crypt else "Кромная долина"

func map_area_key()->String:
 if mine.floor_id>0:return mine.key()
 return "crypt" if crypt else "land"

func retain_transition():
 var tree:=get_tree()
 tree.set_meta("progress",[attrs,points,skill_points,mastery,weapon.visible,panel.assign,hunger,fatigue,learned,xp,level,weapon_id,sectors])
 tree.set_meta("bag",bag)
 tree.set_meta("equipment",equipment)
 tree.set_meta("bottles",bottles)
 tree.set_meta("hp",hp)
 tree.set_meta("mp",mp)
 if not story.state.is_empty():tree.set_meta(str(story.SAVE_KEY),story.state)
 tree.set_meta("villager_clock",villagers.minutes)
var roofs=[]
var bag={"herb":0,"bread":0,"meat":0,"ore":0,"mana":3}
var seals=[]
var gate
var gate_body
var gate_rect
var weapon:Node3D
var ranged_weapon=preload("res://Код/ДальнееОружие.gd").new()
const Water=preload("res://Код/ВодныйИмпульс.gd")
var water=Water.new()
const Air=preload("res://Код/ВоздушныйТолчок.gd")
var air=Air.new()
var grip:BoneAttachment3D
var weapon_id=""
var panel
var picked=[]
const FieldChest=preload("res://Код/КладовыеСундуки.gd")
var loot=[]
var chase=false
var attack_time=0.
var hunt_notice:=""
var hunt_notice_until:=0
func populate(node,zone):
 node.add_child(zone)
 for o in zone.get_children():
  var id=str(o.name)
  if not crypt:o.position.y+=terrain.ground_y(o.position.x,o.position.z)
  if id.length()==3 and id.begins_with("H"):
   roofs.append(o)
   o.set_meta("shell",o.find_children("*","MeshInstance3D",true,false))
  if id.begins_with("Колонна") or id.begins_with("P08") or id.begins_with("Руины"):
   var stone=StandardMaterial3D.new()
   stone.albedo_texture=preload("res://Ресурсы игры/rocky_terrain_02_diff_1k.jpg")
   stone.uv1_triplanar=true
   stone.uv1_world_triplanar=true
   stone.albedo_color=Color(.62,.59,.56)
   for mesh in o.find_children("*","MeshInstance3D",true,false):mesh.material_override=stone
  if o is FieldChest and o.valid_profile():
   var chest_foot:Vector2=o.get_meta("foot")
   o.body=solid(o,chest_foot.x,chest_foot.y,node,.60)
   if not o.opened():loot.append(o)
  elif o.has_meta("foot") and not (not crypt and id in ["ROCK01","ROCK02","ROCK03"]):
   var size=o.get_meta("foot")
   solid(o,size.x,size.y,node)
  if o is Wildlife:
   var spawn_id:=str(o.get_meta("wildlife_id",""))
   if spawn_id.is_empty() or spawn_id in get_tree().get_meta("harvest",[]):
    zone.remove_child(o)
    o.queue_free()
    continue
   o.begin_huntable(self)
   enemies.append(o)
  if id.begins_with("Гоблин") or id.begins_with("Волк"):
   if story.barn_member_defeated(o):
    zone.remove_child(o)
    o.queue_free()
    continue
   o.set_meta("home",o.position)
   o.set_meta("hp",70.)
   if id.begins_with("Волк"):
    o.set_meta("animal_character",AnimalBrain.traits("wolf",str(o.get_meta("encounter_id",str(zone.name)+"/"+id))))
   o.set_meta("timer",0.)
   o.set_meta("step",1)
   o.set_meta("max_hp",o.get_meta("hp"))
   enemies.append(o)
   var animator=o.find_children("*","AnimationPlayer",true,false)[0]
   o.set_meta("actor",animator)
   play(animator,"idle")
   print("Goblin ",animator.get_animation_list())
  if id=="Врата":
   gate=o
   solid(o,4,.6,node)
   gate_body=node.get_child(-1)
   gate_rect=obstacles.back()
  if not crypt:villagers.register(o)
  if id=="V01":
   portal=o.position
   if not crypt:
    story.bind_crypt(o)
    dress_crypt_entrance(o)
  if id.begins_with("PLANT") and id.replace("PLANT","F") in get_tree().get_meta("harvest",[]):
   o.hide()
   continue
  var harvesting=id in ["PLANT01","PLANT02","PLANT03","PLANT04","Сундук","Кость"]
  if not crypt and (id in ["ROCK01","ROCK02","ROCK03"] or (id.begins_with("PLANT") and str(id.substr(5)).to_int() in range(5,13))):
   harvesting=true
   o.set_meta("resource_id","ore" if id.begins_with("ROCK") else "fiber")
  if not crypt and id in ["WorkshopWood","StreetWood"]:
   harvesting=true
   o.set_meta("resource_id","wood")
   o.set_meta("resource_count",2)
   o.set_meta("keep_after_harvest",true)
  if harvesting:
   if id in get_tree().get_meta("harvest",[]):
    if not o.get_meta("keep_after_harvest",false):o.hide()
   else:loot.append(o)
  if id.begins_with("Огонь") or id.begins_with("P08"):
   var light=OmniLight3D.new()
   light.light_color=Color("ff993c")
   light.light_energy=3. if crypt else .55
   light.omni_range=6 if crypt else 3
   node.add_child(light)
   light.position=o.position+Vector3.UP*(.2 if crypt else 1.4)
   if crypt and id=="Огонь0":
    light.light_color=Color("ffb36b")
    light.light_energy=2.2
    light.omni_range=5.5
    light.omni_attenuation=1.35
    # Lift the mouth of the descent without lighting unrevealed rooms.
    var threshold=OmniLight3D.new()
    threshold.name="СветПорога"
    threshold.light_color=Color("ffcb8a")
    threshold.light_energy=1.9
    threshold.omni_range=5.5
    threshold.omni_attenuation=1.6
    threshold.position=Vector3(0,1.55,5.8)
    threshold.visible=false
    node.add_child(threshold)
  if id=="Босс" and crypt and mine.floor_id==0 and zone.name=="Склеп" and story.has_fact(story.CRYPT_BOSS):
   zone.remove_child(o)
   o.queue_free()
   continue
  if id in ["Босс","Страж1","Страж2"] or id.begins_with("NPC") or id=="Лиса":
   if id!="Лиса":preload("res://Код/Оформление.gd").hair(o,"Female" in o.scene_file_path)
   var players=o.find_children("*","AnimationPlayer",true,false)
   if players:play(players[0],"survey" if id=="Лиса" else "idle")
   if id in ["Босс","Страж1","Страж2"]:
    o.set_meta("hp",145. if id=="Босс" else 60.)
    o.set_meta("timer",0.)
    o.set_meta("max_hp",o.get_meta("hp"))
    enemies.append(o)
func release(node):
 villagers.unregister(node)
 roofs=roofs.filter(func(o):return is_instance_valid(o) and not node.is_ancestor_of(o))
 if target and node.is_ancestor_of(target):target=null
 enemies=enemies.filter(func(m):return not node.is_ancestor_of(m))
 for r in node.get_meta("rects",[]):obstacles.erase(r)
 loot=loot.filter(func(o):return is_instance_valid(o) and not node.is_ancestor_of(o))
func dress(body,k):
 var model=load("res://Ресурсы игры/Долина/"+k+".gltf").instantiate()
 hero_model=model
 body.add_child(model)
 preload("res://Код/Оформление.gd").style_hero(model,k=="Female",avatar_look())
 var sk=model.find_children("*","Skeleton3D",true,false)[0]
 grip=BoneAttachment3D.new()
 sk.add_child(grip)
 grip.bone_name="hand_r"
 ranged_weapon.prepare(self,sk)
 weapon=Node3D.new()
 grip.add_child(weapon)
 var p=model.find_children("*","AnimationPlayer",true,false)[0]
 print("RIG ",model.find_children("*","Skeleton3D",true,false)[0].get_bone_count()," ",p.get_animation_list())
 SwimPose.install(p,sk)
 play(p,"idle")
 return p
func set_weapon(id:String)->bool:
 if not id.is_empty() and (not Profiles.WEAPONS.has(id) or bag.get(id,0)<1):return false
 for child in weapon.get_children():
  weapon.remove_child(child)
  child.queue_free()
 if weapon_id!=id:
  sword_correction_until=0.
  sword_repeat_target=null
  sword_repeat_until=0.
  sword_dash_pending=false
  sword_dash_window=0.
  ranged_weapon.spear_travel=0.
  ranged_weapon.spear_exhausted_until=0.
 weapon_id=id
 weapon.visible=not id.is_empty()
 if weapon.visible:
  var data:Dictionary=Profiles.WEAPONS[id]
  grip.bone_name=data.get("hand","hand_r")
  var model=load("res://Ресурсы игры/"+data.path).instantiate()
  weapon.add_child(model)
  Profiles.mount_weapon(model,id,get_tree().get_meta("model","Male")=="Female")
  # The atlas excludes the held item, just as it excludes the avatar.
  for mesh in model.find_children("*","MeshInstance3D",true,false):mesh.layers=2
 return true
func equip_weapon(id:String)->bool:
 if not Profiles.WEAPONS.has(id) or bag.get(id,0)<1:return false
 var next_weapon:="" if weapon_id==id else id
 if not bag_capacity.can_change_worn(bag,bottles,equipment,weapon_id,equipment,next_weapon):
  report_full_bag()
  return false
 return set_weapon(next_weapon)
func play(p,s):
 for k in p.get_animation_list():
  if s in k.to_lower():
   if p.current_animation!=k:
    p.get_animation(k).loop_mode=Animation.LOOP_LINEAR
    p.play(k,.12)
   break
# Visual shell at the story portal: retain V01, its collider and interaction coordinates.
func dress_crypt_entrance(entrance:Node3D):
 for mesh in entrance.find_children("*","MeshInstance3D",true,false):mesh.hide()
 var stone=StandardMaterial3D.new()
 stone.albedo_texture=preload("res://Ресурсы игры/cobblestone_floor_01_diff_1k.jpg")
 stone.uv1_triplanar=true
 stone.uv1_world_triplanar=true
 stone.uv1_scale=Vector3.ONE*.65
 stone.albedo_color=Color(.78,.76,.71)
 stone.roughness=1.
 var shadow=StandardMaterial3D.new()
 shadow.albedo_color=Color(.125,.101,.078)
 shadow.roughness=1.
 # Door recess and hillside-facing buttresses.
 crypt_arch_block(entrance,stone,Vector3(0,.146,-.021),Vector3(.58,.292,.67))
 crypt_arch_block(entrance,stone,Vector3(0,.324,-.047),Vector3(.49,.118,.63))
 crypt_arch_block(entrance,shadow,Vector3(0,.209,.318),Vector3(.304,.376,.015))
 for sign_x in [-1,1]:
  crypt_arch_block(entrance,stone,Vector3(sign_x*.228,.135,.356),Vector3(.124,.27,.25))
  crypt_arch_block(entrance,stone,Vector3(sign_x*.177,.131,.472),Vector3(.093,.262,.074))
  crypt_arch_block(entrance,stone,Vector3(sign_x*.209,.024,.401),Vector3(.14,.048,.213))
 for i in range(7):
  var angle:=PI*float(i)/6.
  crypt_arch_block(entrance,stone,Vector3(cos(angle)*.173,.249+sin(angle)*.166,.471),Vector3(.112,.067,.088),angle)
 # Two entry treads, kept behind the player's interaction spot.
 crypt_arch_block(entrance,stone,Vector3(0,.012,.535),Vector3(.42,.024,.127))
 crypt_arch_block(entrance,stone,Vector3(0,.021,.486),Vector3(.373,.042,.08))

func crypt_arch_block(entrance:Node3D, mat:Material, at:Vector3, dimensions:Vector3, roll:=0.):
 var part:=MeshInstance3D.new()
 var block:=BoxMesh.new()
 block.size=dimensions
 part.mesh=block
 part.material_override=mat
 part.position=at
 part.rotation.z=roll
 entrance.add_child(part)

func solid(o,w,depth,node,height:=4.):
 var b=StaticBody3D.new()
 node.add_child(b)
 b.position=o.position+Vector3.UP*height*.5
 var c=CollisionShape3D.new()
 c.shape=BoxShape3D.new()
 c.shape.size=Vector3(w,height,depth)
 b.add_child(c)
 var r=Rect2(Vector2(o.position.x,o.position.z)-Vector2(w,depth)*.5,Vector2(w,depth)).grow(.42)
 obstacles.append(r)
 if not node.has_meta("rects"):node.set_meta("rects",[])
 node.get_meta("rects").append(r)
 return b
func camera_focus_point()->Vector3:
 if not camera_unlocked or crypt:return hero.position
 var level:float=terrain.water_surface(camera_shown)
 return Vector3(camera_shown.x,maxf(float(terrain.ground_y(camera_shown.x,camera_shown.y)),level),camera_shown.y)

func camera_stream_point(shown:=false)->Vector3:
 if crypt or not camera_unlocked:return Vector3.INF
 var point:=camera_shown if shown else camera_wanted
 return Vector3(point.x,0.,point.y)

func center_camera()->void:
 camera_unlocked=false
 camera_direction=Vector2.ZERO
 camera_edge_seconds=0.
 camera_mouse_seen=false
 follow()

func camera_ready_at(point:Vector2)->bool:
 for offset in [Vector2.ZERO,Vector2(-CAMERA_WAIT_TILES,0.),Vector2(CAMERA_WAIT_TILES,0.),Vector2(0.,-CAMERA_WAIT_TILES),Vector2(0.,CAMERA_WAIT_TILES)]:
  var sample:Vector2=point+offset
  var key:Vector2i=terrain.index(Vector3(sample.x,0.,sample.y))
  if terrain.chunk_in_exterior(key) and not terrain.active.has(key):return false
 return true

func move_edge_camera(dt:float,pixel:Vector2,rect:Rect2)->void:
 if crypt or not camera_mouse_seen or not rect.has_point(pixel):
  camera_edge_seconds=0.
  return
 var q:=pixel-rect.position
 var aim_dir:=Vector2(
  clampf((q.x-rect.size.x+CAMERA_EDGE)/CAMERA_EDGE,0.,1.)-clampf((CAMERA_EDGE-q.x)/CAMERA_EDGE,0.,1.),
  clampf((q.y-rect.size.y+CAMERA_EDGE)/CAMERA_EDGE,0.,1.)-clampf((CAMERA_EDGE-q.y)/CAMERA_EDGE,0.,1.))
 if aim_dir.length_squared()<.001:
  camera_edge_seconds=0.
  camera_direction=Vector2.ZERO
 else:
  if not camera_unlocked:
   camera_shown=Vector2(hero.position.x,hero.position.z)
   camera_wanted=camera_shown
   camera_unlocked=true
  if aim_dir.dot(camera_direction)<.06:camera_edge_seconds=0.
  camera_direction=aim_dir
  camera_edge_seconds+=dt
  var speed:=lerpf(23.,165.,smoothstep(.3,2.1,camera_edge_seconds))
  var bounds:Rect2=terrain.exterior_bounds(2.)
  var candidate:Vector2=(camera_wanted+aim_dir.limit_length()*speed*dt).clamp(bounds.position,bounds.end)
  # Don't let a fast edge scroll leave the rendered world several cells behind.
  camera_wanted=camera_shown+(candidate-camera_shown).limit_length(48.)
 if camera_unlocked:
  var step:=camera_shown.move_toward(camera_wanted,maxf(1.0,215.*dt))
  if camera_ready_at(step):
   camera_shown=step
   follow()

func follow():
 var focus:=camera_focus_point()
 var offset=Vector3(0,12,10)
 if not crypt:
  var village=smoothstep(-230.,-212.,focus.z)*(1.-smoothstep(-148.,-130.,focus.z))
  offset=Vector3(0,14,12).lerp(Vector3(0,15,13),village)
  cam.size=lerpf(25.,29.,village)
 cam.position=focus+offset
 cam.look_at(focus)
 if not crypt:
  for obj in roofs:
   if not is_instance_valid(obj):continue
   var delta=hero.position-obj.global_position
   var fade=false
   if not camera_unlocked and abs(delta.x)<8 and delta.z<7 and delta.z> -15:
    for m in obj.get_meta("shell"):
     var box=(m.global_transform*m.get_aabb()).grow(.46)
     if box.intersects_segment(cam.global_position,hero.global_position+Vector3.UP*.65)!=null:
      fade=true
      break
   if not fade and not obj.get_meta("fade",false):continue
   obj.set_meta("fade",fade)
   for mesh in obj.get_meta("shell"):
    var bounds=(mesh.global_transform*mesh.get_aabb()).grow(.46)
    mesh.visible=not fade or bounds.intersects_segment(cam.global_position,hero.global_position+Vector3.UP*.65)==null
func cell(v):
 return Vector2i(round(v.x),round(v.z))
var pursuit=0.
const ARRIVAL = .11
const WAYPOINT = .15
const DRIVE_ACCEL = 24.
const BRAKE_ACCEL = 30.
var stop_timer=0.
var command_goal=Vector3.INF
var repath_used=false
var facing_ready=false
func command_route(point):
 dash_time=0.
 command_goal=point
 stop_timer=0.
 repath_used=false
 far_travel=false
 far_waiting=false
 far_route.clear()
 far_leg=Vector3.INF
 if not crypt and not chase and point.is_finite() and terrain.exterior_bounds(.4).has_point(Vector2(point.x,point.z)) and Vector2(hero.position.x-point.x,hero.position.z-point.z).length()>40.:
  path.clear()
  if not terrain.walkable_water(Vector2(point.x,point.z)):
   command_goal=Vector3.INF
   return
  far_travel=true
  far_waiting=true
  far_planner.begin(terrain)
  return
 route(point)

func stop_far_travel()->void:
 far_travel=false
 far_waiting=false
 far_route.clear()
 far_leg=Vector3.INF
 command_goal=Vector3.INF

func next_travel_leg()->void:
 if not far_travel or not command_goal.is_finite():return
 var here:=Vector2(hero.position.x,hero.position.z)
 var final:=Vector2(command_goal.x,command_goal.z)
 if here.distance_to(final)<.33:
  stop_far_travel()
  return
 if far_waiting:
  if not far_planner.ready:return
  far_waiting=false
  far_route=far_planner.plan(here,final)
 while far_route.size()>1 and far_route[0].distance_to(here)<.70:far_route.pop_front()
 if far_route.is_empty():
  stop_far_travel()
  panel.signal_kind=3
  panel.until=Time.get_ticks_msec()+900
  return
 var goal:=far_route[0]
 if far_route.size()==1:goal=final
 var next_point:=here+(goal-here).limit_length(31.)
 far_leg=Vector3(next_point.x,terrain.ground_y(next_point.x,next_point.y),next_point.y)
 stop_timer=0.
 repath_used=false
 route(far_leg)
 if path.is_empty():
  stop_far_travel()
  panel.signal_kind=3
  panel.until=Time.get_ticks_msec()+900

func clear_segment(a,b):
 for r in obstacles:
  if r.has_point(b) or Geometry2D.segment_intersects_segment(a,b,r.position,r.position+Vector2(r.size.x,0))!=null or Geometry2D.segment_intersects_segment(a,b,r.position,r.position+Vector2(0,r.size.y))!=null or Geometry2D.segment_intersects_segment(a,b,r.end,r.end-Vector2(r.size.x,0))!=null or Geometry2D.segment_intersects_segment(a,b,r.end,r.end-Vector2(0,r.size.y))!=null:return false
 return true
func route(point):
 var a=cell(hero.position)
 var goal=cell(point)
 var here=Vector2(hero.position.x,hero.position.z)
 var dest=Vector2(point.x,point.z)
 path.clear()
 if crypt:
  if abs(dest.x)>=2499.6 or abs(dest.y)>=2499.6:return
 elif not terrain.exterior_bounds(.4).has_point(dest):return
 if not crypt and not terrain.active.has(terrain.index(point)):return
 if clear_segment(here,dest):
  path=[dest]
  return
 grid.region=Rect2i(a-Vector2i(48,48),Vector2i(97,97))
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 grid.fill_solid_region(grid.region,crypt)
 if crypt:
  for pt in terrain.tiles:
   if grid.is_in_boundsv(pt):grid.set_point_solid(pt,false)
 for r in obstacles:
  for x in range(floor(r.position.x),ceil(r.end.x)+1):
   for y in range(floor(r.position.y),ceil(r.end.y)+1):
    if grid.is_in_bounds(x,y) and r.has_point(Vector2(x,y)):grid.set_point_solid(Vector2i(x,y))
 if not grid.is_in_boundsv(goal):return
 grid.set_point_solid(a,false)
 var raw=grid.get_id_path(a,goal,true)
 if raw.is_empty():return
 var cursor=here
 while not raw.is_empty():
  if clear_segment(cursor,dest):
   path.append(dest)
   return
  var j=raw.size()-1
  while j>=0 and not clear_segment(cursor,Vector2(raw[j])):j-=1
  if j<0:break
  cursor=Vector2(raw[j])
  path.append(cursor)
  raw=raw.slice(j+1)
func save_session()->bool:
 var cfg=ConfigFile.new()
 var file="user://test-ui.cfg" if "--test-ui" in OS.get_cmdline_user_args() else "user://options.cfg"
 if cfg.load(file)!=OK or not cfg.has_section("hero"):return false
 var data={"progress":[attrs,points,skill_points,mastery,weapon.visible,panel.assign,hunger,fatigue,learned,xp,level,weapon_id,sectors],"bag":bag,"equipment":equipment,"harvest":get_tree().get_meta("harvest",[]),"hp":maxf(hp,1.),"mp":mp,"bottles":bottles,"return":crypt and mine.floor_id==0,"checkpoint":CRYPT_RETURN if crypt and mine.floor_id==0 else story.checkpoint(hero.position),"mine_floor":mine.floor_id,"mine_cleared":mine.cleared,"mine_explored":mine.explored,"villager_clock":villagers.minutes,"water_deaths":water_deaths}
 for k in data:cfg.set_value("session",k,data[k])
 if not story.state.is_empty():cfg.set_value("session",str(story.SAVE_KEY),story.state)
 if not east_cart.state.is_empty():cfg.set_value("session",str(east_cart.SAVE_KEY),east_cart.state)
 return cfg.save(file)==OK
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(panel):save_session()
func crypt_corridor_pick(front:Dictionary,origin:Vector3,direction:Vector3)->Dictionary:
 if not crypt or mine.floor_id!=0 or terrain.get_node_or_null("Склеп")==null:return {}
 var blocker=front.get("collider")
 if not is_instance_valid(blocker) or not blocker.get_meta(&"story_crypt_camera_edge",false):return {}
 var space=get_world_3d().direct_space_state
 var query=PhysicsRayQueryParameters3D.create(origin,origin+direction*80.,1,[hero.get_rid(),front.rid])
 var floor_hit:Dictionary=space.intersect_ray(query)
 var floor_body=floor_hit.get("collider")
 if not is_instance_valid(floor_body) or not floor_body.get_meta(&"story_crypt_walk_floor",false):return {}
 var point:Vector3=floor_hit.position
 # Only the upper cross passage, where the low near wall masks walkable floor.
 if absf(point.x)<2.35 or absf(point.x)>15.8:return {}
 if point.z<=-4.85 or point.z>=-1.15:return {}
 var from:=Vector2(hero.position.x,hero.position.z)
 var to:=Vector2(point.x,point.z)
 if from.distance_to(to)>10.0 or not terrain.sight(point) or not clear_segment(from,to):return {}
 # The fallback is a ground move: never grants a through-wall target or attack.
 return floor_hit

func _unhandled_input(e):
 if e is InputEventMouseMotion and panel.mode=="":camera_mouse_seen=true
 if e is InputEventKey and e.pressed and not e.echo:
  if e.physical_keycode==KEY_SPACE and panel.mode=="" and camera_unlocked:
   center_camera()
   return
  panel.command(e.physical_keycode)
  return
 if panel.mode!="":return
 if e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_LEFT and not panel.aim and mine.click_use(e.position):return
  if panel.aim and e.button_index==2:
   panel.aim=false
   return
  var origin=cam.project_ray_origin(e.position)
  var direction:=cam.project_ray_normal(e.position)
  var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+direction*80,1,[hero.get_rid()]))
  if e.button_index==MOUSE_BUTTON_RIGHT and panel.empty_crypt_skill_at(e.position):
   # An unassigned HUD cell can reveal a normal ground command, never target or cutaway.
   if hit.is_empty() or not hit.collider.has_meta(&"story_crypt_walk_floor"):return
   var point:Vector3=hit.position
   if not terrain.sight(point) or not clear_segment(Vector2(hero.position.x,hero.position.z),Vector2(point.x,point.z)):return
   for mob in enemies:
    if is_instance_valid(mob) and mob.visible and mob.position.distance_to(point)<1.8:return
   target=null
   chase=false
   command_route(point)
   panel.destination=point
   panel.signal_kind=0
   panel.until=Time.get_ticks_msec()+900
   return
  if mine.floor_id>0 and e.button_index==MOUSE_BUTTON_RIGHT:
   var floor_hit:Variant=Plane(Vector3.UP,0.).intersects_ray(origin,direction)
   if floor_hit is Vector3 and terrain.tiles.has(cell(floor_hit)) and terrain.sight(floor_hit):
    # A cutaway wall may be between camera and a visible tile. Keep normal route collisions.
    hit={"position":floor_hit}
  if not hit:
   if e.button_index==2:
    path.clear()
    command_goal=Vector3.INF
    stop_timer=0.
   chase=false
   if panel.aim and targeted_spell(panel.aim_id)!=null:
    if panel.aim_id==Air.ID:air.feedback("empty")
    panel.aim=false
   return
  target=null
  if e.button_index==MOUSE_BUTTON_LEFT and panel.aim and panel.aim_id==Air.ID:
   # The directed push needs the nearest point to the click, not the last member of a group.
   var nearest:=1.8
   for mob in enemies:
    if not is_instance_valid(mob) or not mob.visible or mob is Wildlife:continue
    var distance:float=mob.position.distance_to(hit.position)
    if distance<nearest and (not mob.has_meta("storage_rat") or distance<.58):
     nearest=distance
     target=mob
  else:
   for mob in enemies:
    if mob.visible and not mob is Wildlife and mob.position.distance_to(hit.position)<(.58 if mob.has_meta("storage_rat") else 1.8):target=mob
  # A wildlife hitbox does not block movement. The known ground or wall stops the picking ray.
  if not crypt and (e.button_index==MOUSE_BUTTON_RIGHT or (e.button_index==MOUSE_BUTTON_LEFT and panel.aim)):
   var wildlife_query:=PhysicsRayQueryParameters3D.create(origin,hit.position,Wildlife.PICK_LAYER)
   wildlife_query.collide_with_bodies=false
   wildlife_query.collide_with_areas=true
   var picked_wildlife:=get_world_3d().direct_space_state.intersect_ray(wildlife_query)
   if not picked_wildlife.is_empty():
    var candidate:Node3D=picked_wildlife.collider.get_parent()
    if candidate is Wildlife and candidate.is_visible_in_tree() and candidate in enemies:target=candidate
  # A rescued floor click never discovers a target.
  if target==null and e.button_index==MOUSE_BUTTON_RIGHT:
   var under_edge:=crypt_corridor_pick(hit,origin,direction)
   if not under_edge.is_empty():hit=under_edge
  chase=e.button_index==2 and target!=null
  if e.button_index==2:
   command_route(target.position if chase else hit.position)
   var valid=far_travel or (path.size()>0 and Vector2(path.back()).distance_to(Vector2(hit.position.x,hit.position.z))<1.6)
   panel.destination=hit.position
   panel.signal_kind=1 if chase else (2 if hit.position.distance_to(portal)<4 else (0 if valid else 3))
   panel.until=Time.get_ticks_msec()+900
  elif e.button_index==1 and panel.aim:
   if panel.aim_id==4:request_dash(hit.position)
   elif targeted_spell(panel.aim_id)!=null:targeted_spell(panel.aim_id).cast(self,target)
   elif target:action(1)
   panel.aim=false
var bottles=4
func action(i):
 if i==4:
  save_session()
  get_tree().change_scene_to_file("res://Сцены/Меню.tscn")
 elif i==3 and collect():return
 elif i==3 and hero.position.distance_to(portal)<5:
  story.see_story_crypt()
  get_tree().set_meta("progress",[attrs,points,skill_points,mastery,weapon.visible,panel.assign,hunger,fatigue,learned,xp,level,weapon_id,sectors])
  get_tree().set_meta("bag",bag)
  get_tree().set_meta("equipment",equipment)
  get_tree().set_meta("crypt",not crypt)
  get_tree().set_meta("return",crypt)
  get_tree().set_meta("bottles",bottles)
  get_tree().set_meta("hp",hp)
  get_tree().set_meta("mp",mp)
  get_tree().reload_current_scene()
 elif i==3 and story.interact():return
 elif i==3 and east_cart.interact():return
 elif i==3 and villagers.talk(conversation_target()):return
 elif i==2 and bottles and hp<max_hp() and cd<=0:
  var patient={"hp":hp,"max_hp":max_hp(),"count":bottles}
  Battle.drink(patient,50)
  hp=patient.hp
  bottles=patient.count
  cd=1.
 elif i<2:cast_skill(i)
func sword_packet(basic:bool,convert:bool,counter:bool,conditional:=0.)->Array:
 var stats=attack_stats(0)
 var base=(8. if basic else 18.)+(4. if counter else 0.)
 if not convert:return [stats,{"physical":base+conditional}]
 var raw=base+stats.weapon.physical
 stats.weapon={}
 return [stats,{"physical":raw*.75+conditional,"fire":raw*.25}]
func sword_line_open(mark:Node3D)->bool:
 if not is_instance_valid(mark) or not mark.is_visible_in_tree() or (crypt and not terrain.sight(mark.position)):return false
 # Check from the attacker, not from the overhead camera: a cutaway can hide an opaque wall.
 var ray:=PhysicsRayQueryParameters3D.create(hero.global_position+Vector3.UP,mark.global_position+Vector3.UP,1,[hero.get_rid()])
 var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
 return hit.is_empty() or hit.collider==mark or mark.is_ancestor_of(hit.collider)

func sword_contact(packet:Array,victim:Dictionary,blade:bool,mark:Node3D)->float:
 # Preserve the passive's stricter pre-existing visibility checks in addition to the contact gate.
 var rank:=branch_bonus("sword_correction") if blade else 0.
 if rank<=0. or not ranged_weapon.clear_line(hero.global_position,mark.global_position) or not visible_from(hero.global_position+Vector3.UP*.8,mark.global_position):
  return Battle.strike(packet[0],victim,packet[1])
 var stats:Dictionary=packet[0]
 if sword_correction_until>sword_clock:
  stats["accuracy"]=stats.get("accuracy",0.)+rank*200.
  sword_correction_until=0.
 # The exact same roll decides whether the attack misses and whether the passive is armed.
 var roll:=randf()
 if roll>=Battle.hit_chance(stats,victim) and sword_clock>=sword_correction_ready_at:
  sword_correction_until=sword_clock+3.
  sword_correction_ready_at=sword_clock+8.
 return Battle.strike(stats,victim,packet[1],{},roll)

func cast_skill(id:int,basic:bool=false):
 if id not in [0,1,3,5] or (not learned_skill(id) and not (basic and id==0)) or cooldowns[id]>0. or mp<skill_mana_cost(id):return
 if id==5:
  if hp>=max_hp():return
  hp=minf(max_hp(),hp+24.+branch_bonus("self_heal"))
  var ward:=branch_bonus("self_ward")
  if ward>0. and self_ward_cd<=0.:
   self_ward_hp=ward
   self_ward_time=3.
   self_ward_cd=8.
  mp-=skill_mana_cost(id)
  cooldowns[id]=skill_cooldown(id)
  return
 if id==3:
  guard_time=3.+branch_bonus("guard_time")
  cooldowns[id]=skill_cooldown(id)
  return
 if not is_instance_valid(target):
  target=null
  for candidate in enemies:
   if not candidate.visible or candidate is Wildlife:continue
   if not target or hero.position.distance_to(candidate.position)<hero.position.distance_to(target.position):target=candidate
 if id==0 and ranged_weapon.active():
  if basic:ranged_weapon.start(target)
  return
 if not target or not target.visible or hero.position.distance_to(target.position)>skill_range(id):return
 if (target is Wildlife or (id==0 and weapon_id in ["sword","blade"])) and not sword_line_open(target):return
 attack_time=.52
 hero.rotation.y=atan2(target.position.x-hero.position.x,target.position.z-hero.position.z)
 anim.play("Sword_Attack" if id==0 else "Spell_Simple_Shoot",.1)
 mp-=skill_mana_cost(id)
 cooldowns[id]=skill_cooldown(id)
 var victim={"hp":target.get_meta("hp"),"physical":target.get_meta("armor",0.),"fire":target.get_meta("fire_resist",0.)}
 if id==0:
  var blade:bool=weapon_id in ["sword","blade"]
  var reply=not basic and blade and counter_ready>0. and shield_sword_cd<=0.
  var rune_cost=3. if reply and learned_skill(RUNE_COUNTER) else 6.
  var fire=not basic and blade and learned_skill(RUNE_SWORD) and rune_cd<=0. and mp>=rune_cost
  var repeat_ready:bool=blade and branch_bonus("sword_repeat")>0. and sword_repeat_target==target and sword_repeat_until>sword_clock
  var max_health:float=target.get_meta("max_hp",0.)
  var opening_ready:bool=blade and branch_bonus("sword_opening")>0. and max_health>0. and victim.hp>max_health*.75 and float(target.get_meta("sword_opening_until",0.))<=sword_clock
  var conditional:float=(branch_bonus("sword_repeat") if repeat_ready else 0.)+(branch_bonus("sword_opening") if opening_ready else 0.)
  var packet=sword_packet(basic,fire,reply,conditional)
  if blade:sword_dash_window=0.
  var dealt:=sword_contact(packet,victim,blade,target)
  if dealt>0.:
   if blade and branch_bonus("sword_repeat")>0.:
    sword_repeat_target=null if repeat_ready else target
    sword_repeat_until=0. if repeat_ready else sword_clock+3.
   if opening_ready:target.set_meta("sword_opening_until",sword_clock+8.)
   if fire:
    mp-=rune_cost
    rune_cd=8.
   if reply:
    counter_ready=0.
    shield_sword_cd=9.
 else:Battle.strike(attack_stats(id),victim,Battle.skills[id])
 finish_weapon_contact(target,victim.hp)

func weapon_contact(mark:Node3D,stats:Dictionary,packet:Dictionary,on_hit:=Callable())->float:
 var victim={"hp":mark.get_meta("hp"),"physical":mark.get_meta("armor",0.),"fire":mark.get_meta("fire_resist",0.)}
 var dealt:float=Battle.strike(stats,victim,packet)
 # Before encounter completion can save/level-up; other attack callers keep the same path.
 if dealt>0. and on_hit.is_valid():on_hit.call()
 finish_weapon_contact(mark,victim.hp)
 return dealt

func finish_weapon_contact(mark:Node3D,health:float)->void:
 if not is_instance_valid(mark) or mark.is_queued_for_deletion():return
 var previous:float=mark.get_meta("hp")
 mark.set_meta("hp",health)
 if mark is Wildlife:
  if previous<=0.:return
  if health<=0.:
   var id:=str(mark.get_meta("wildlife_id"))
   var harvested:Array=get_tree().get_meta("harvest",[])
   var parts:=PackedStringArray()
   if not id in harvested:
    harvested.append(id)
    get_tree().set_meta("harvest",harvested)
    for item in mark.data.drops:
     var count:int=mark.data.drops[item]
     bag[item]=bag.get(item,0)+count
     parts.append(("%s × %d")%["Мясо" if item=="meat" else "Кость",count])
    earn(mark.data.xp)
    hunt_notice="Добыча: "+", ".join(parts)
    hunt_notice_until=Time.get_ticks_msec()+3600
    save_session()
   enemies.erase(mark)
   mark.queue_free()
   if target==mark:
    target=null
    chase=false
  elif health<previous:mark.alarm_from_hit()
  return
 if health<previous and mark.has_meta("animal_character"):mark.set_meta("animal_alarm_until",sword_clock+3.)
 if mark.get_meta("hp")<=0:
  if story.repulse(mark):
   chase=false
   if target==mark:target=null
   return
  var mine_enemy_id:=int(mark.get_meta("mine_enemy",0))
  if mine_enemy_id>0 and mine_enemy_id in mine.cleared:return
  var barn=story.resolve_barn_member(mark)
  if barn and not story.barn_member_defeated(mark):return
  var boss=story.is_story_boss(mark)
  var persist_boss=boss and story.should_record_boss(mark)
  var before_boss=[xp,level,points,skill_points,hp,mp,book_notice,book_until] if persist_boss else []
  var before_rewards=bag.duplicate() if persist_boss else {}
  if not barn:earn(12 if mark.has_meta("storage_rat") else 160 if mark.name=="Босс" else (24 if mark.name.begins_with("Волк") else 36))
  if mine_enemy_id>0:
   mine.record_fall(mark)
   save_session()
  if boss and crypt:
   var gained_read=award_book(SKILL_BOOK,"crypt_boss")
   var gained_path=award_book(PATH_BOOK,"crypt_boss_path")
   if gained_read and gained_path:book_notice="Получены: Книга навыка и Книга пути"
   if persist_boss:
    if not story.record_boss(mark):
     xp=before_boss[0]
     level=before_boss[1]
     points=before_boss[2]
     skill_points=before_boss[3]
     hp=before_boss[4]
     mp=before_boss[5]
     book_notice=before_boss[6]
     book_until=before_boss[7]
     bag=before_rewards
     mark.set_meta("hp",1.)
     return
   elif gained_read or gained_path:save_session()
  enemies.erase(mark)
  mark.queue_free()
  if target==mark:target=null


func request_dash(point:Vector3)->bool:
 if not learned_skill(4) or cooldowns[4]>0. or mp<Profiles.MANA[4] or not hero.is_on_floor():return false
 var here=Vector2(hero.position.x,hero.position.z)
 var delta=Vector2(point.x,point.z)-here
 if delta.length()<.4:return false
 var dest=here+delta.limit_length(Profiles.RANGE[4])
 if swimming or not clear_segment(here,dest) or not terrain.walkable_water_segment(here,dest):return false
 var state=get_world_3d().direct_space_state
 var previous=hero.position.y
 for i in range(1,1+ceili(here.distance_to(dest)*5.)):
  var p=here.lerp(dest,minf(1.,i/(here.distance_to(dest)*5.)))
  var hit=state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,previous+.32,p.y),Vector3(p.x,previous-.4,p.y),1,[hero.get_rid()]))
  if not hit:return false
  previous=hit.position.y
 if hero.test_move(hero.global_transform,Vector3(dest.x-here.x,previous-hero.position.y,dest.y-here.y)):return false
 chase=false
 command_goal=Vector3.INF
 path=[dest]
 stop_timer=0.
 repath_used=true
 dash_time=.38
 sword_dash_pending=weapon_id in ["sword","blade"] and branch_bonus("sword_dash_reach")>0. and sword_dash_cd<=0.
 mp-=Profiles.MANA[4]
 cooldowns[4]=Profiles.COOLDOWN[4]
 return true

func conversation_target()->String:
 if crypt or hero.position.distance_to(portal)<5. or is_instance_valid(target):return ""
 for o in loot:
  if o is FieldChest and not o.reachable(self):continue
  if is_instance_valid(o) and o.visible and hero.position.distance_to(o.position)<2.4:return ""
 for mob in enemies:
  if is_instance_valid(mob) and not mob is Wildlife and mob.visible and hero.position.distance_to(mob.position)<2.8:return ""
 return villagers.nearest()

func conversation_prompt()->String:
 var id:=conversation_target()
 if id.is_empty():return ""
 return "%s · Поговорить: %s"%[panel.key(4),villagers.actors[id].def.name]

func crypt_seal_reachable(obj:Node3D)->bool:
 return is_instance_valid(obj) and hero.position.distance_to(obj.position)<2.5 and terrain.sight(obj.position) and clear_segment(Vector2(hero.position.x,hero.position.z),Vector2(obj.position.x,obj.position.z))

func restore_crypt_seals():
 seals=story.stored_seals()
 for letter:String in seals:
  var seal=terrain.get_node_or_null("Склеп/"+letter)
  if is_instance_valid(seal):seal.rotation.y=PI
 if seals.size()==2 and is_instance_valid(gate):
  gate.hide()
  if is_instance_valid(gate_body):gate_body.queue_free()
  obstacles.erase(gate_rect)
  terrain.gate_open=true
  terrain.fog_origin=Vector2.INF

func collect():
 if crypt and mine.floor_id==0:
  if story.read_crypt_tablet():return true
  for name:String in story.SEAL_KEYS:
   var obj:Node3D=terrain.get_node_or_null("Склеп/"+name)
   if not seals.has(name) and crypt_seal_reachable(obj):
    if story.activate_seal(name):restore_crypt_seals()
    return true
  if not is_instance_valid(terrain.get_node_or_null("Склеп/Босс")) and hero.position.distance_to(Vector3(7,-4,-63))<3:
   portal=hero.position
 for o in loot:
  if o is FieldChest:
   if o.try_open(self):
    if o.opened():loot.erase(o)
    return true
   continue
  if hero.position.distance_to(o.position)<2.4:
   var item:String=o.get_meta("resource_id",{"Кость":"bone","Руда":"ore","Хлеб":"bread","Мясо":"meat","Сундук":"mana"}.get(str(o.name),"herb"))
   var count:=int(o.get_meta("resource_count",1))
   if not can_receive_items({item:count}):
    report_full_bag()
    return true
   var list=get_tree().get_meta("harvest",[])
   list.append(str(o.name))
   get_tree().set_meta("harvest",list)
   if not o.get_meta("keep_after_harvest",false):o.hide()
   loot.erase(o)
   bag[item]=bag.get(item,0)+count
   if item=="wood":save_session()
   if str(o.name)=="Сундук" and award_book(PATH_BOOK,"first_chest"):save_session()
   return true
 return false
func _process(dt):
 if ranged_weapon.world!=null:ranged_weapon.present()
 if not is_instance_valid(panel) or panel.mode!="" or crypt:return
 var viewport:=get_viewport()
 if viewport is Window and not viewport.has_focus():
  camera_mouse_seen=false
  return
 move_edge_camera(dt,viewport.get_mouse_position(),viewport.get_visible_rect())

func _physics_process(dt):
 attack_time-=dt
 if not crypt and panel and (panel.mode=="" or panel.mode=="npc"):villagers.update(dt)
 if not panel or panel.mode!="":
  hero.velocity.x=0.
  hero.velocity.z=0.
  return
 ranged_weapon.tick(dt)
 water.clock+=dt
 air.clock+=dt
 hunger=minf(100,hunger+dt*.02)
 cd=maxf(0.,cd-dt)
 guard_time=maxf(0.,guard_time-dt)
 self_ward_cd=maxf(0.,self_ward_cd-dt)
 if self_ward_time>0.:
  self_ward_time=maxf(0.,self_ward_time-dt)
  if self_ward_time==0.:self_ward_hp=0.
 rune_cd=maxf(0.,rune_cd-dt)
 shield_sword_cd=maxf(0.,shield_sword_cd-dt)
 counter_ready=maxf(0.,counter_ready-dt)
 dash_time=maxf(0.,dash_time-dt)
 sword_clock+=dt
 sword_dash_window=maxf(0.,sword_dash_window-dt)
 sword_dash_cd=maxf(0.,sword_dash_cd-dt)
 if dash_time<=0.:sword_dash_pending=false
 starter_actions.tick(dt)
 for i in cooldowns.size():cooldowns[i]=maxf(0.,cooldowns[i]-dt)
 var d=Vector3(float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT)),0,float(Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_UP)))
 var manual=d.length()>0
 var blocked_chase:=false
 if weapon_id in ["sword","blade"] and chase and is_instance_valid(target) and hero.position.distance_to(target.position)<=ranged_weapon.reach():
  # Only a still-visible target can keep an obstructed near approach active.
  if target.is_visible_in_tree() and (not crypt or terrain.sight(target.position)):
   blocked_chase=not sword_line_open(target)
 if manual:
  chase=false
  stop_far_travel()
  path.clear()
  stop_timer=0.
  command_goal=Vector3.INF
 elif chase and is_instance_valid(target):
  pursuit-=dt
  if pursuit<=0 and (hero.position.distance_to(target.position)>ranged_weapon.reach() or blocked_chase):
   pursuit=.3
   route(target.position)
 if far_travel and command_goal.is_finite() and not manual:
  far_planner.tick(terrain)
  if path.is_empty():next_travel_leg()
 elif far_travel:stop_far_travel()
 while path.size():
  d=Vector3(path[0].x,hero.position.y,path[0].y)-hero.position
  if d.length()>(WAYPOINT if path.size()>1 else ARRIVAL):break
  path.pop_front()
  d=Vector3.ZERO
 if not manual and path.is_empty():
  stop_timer=0.
  if not chase and not far_travel:command_goal=Vector3.INF
 var next_xz:=Vector2(hero.position.x,hero.position.z)+Vector2(d.normalized().x,d.normalized().z)*.3
 if crypt:
  if absf(next_xz.x)>2499.6:d.x=0
  if absf(next_xz.y)>2499.6:d.z=0
 else:
  var bounds:Rect2=terrain.exterior_bounds(.4)
  if next_xz.x<bounds.position.x or next_xz.x>bounds.end.x:d.x=0
  if next_xz.y<bounds.position.y or next_xz.y>bounds.end.y:d.z=0
 if chase and is_instance_valid(target) and hero.position.distance_to(target.position)<ranged_weapon.reach():
  var ranged:bool=ranged_weapon.active()
  var ready_to_stop:bool=ranged_weapon.allowed(target,ranged_weapon.reach()) if ranged else not blocked_chase
  if ready_to_stop:
   d=Vector3.ZERO
   path.clear()
   if ranged_weapon.active():cast_skill(0,true)
 var p2:=Vector2(hero.position.x,hero.position.z)
 var surface:float=terrain.water_surface(p2)
 var bottom:float=hero.position.y if is_inf(surface) else terrain.terrain_surface_y(p2.x,p2.y)
 var was_swimming:=swimming
 var depth:float=0. if is_inf(surface) else surface-bottom
 swimming=depth>(.39 if was_swimming else float(terrain.WALK_WATER_DEPTH)) and hero.position.y<surface+.18
 if not swimming and was_swimming:weapon.visible=not weapon_id.is_empty()
 if swimming:
  dash_time=0.
  sword_dash_pending=false
  weapon.hide()
 elif not crypt and depth<=.08 and hero.is_on_floor():last_bank=hero.position
 var sprint=not swimming and Input.is_physical_key_pressed(KEY_SHIFT)
 # At 2.4 m/s full stamina lasts about 30 m in deep water; treading is not a rest.
 var fatigue_rate:float=(8. if d.length_squared()>.01 else 5.) if swimming else (3. if sprint and d.length()>0 else -2.)
 fatigue=clampf(fatigue+dt*fatigue_rate,0,100)
 if swimming and fatigue>=100.:
  drown()
  return
 var speed=SWIM_SPEED if swimming else (18. if dash_time>0. and not manual else walking_speed()+(3. if sprint and fatigue<100 else 0.))
 var before=hero.position
 var flat=Vector3(hero.velocity.x,0,hero.velocity.z)
 if d.length_squared()<.0001:
  flat=Vector3.ZERO
 else:
  var direction=d.normalized()
  var target_speed=float(speed)
  var final_step=not manual and path.size()==1
  if final_step and dash_time<=0.:
   target_speed=minf(target_speed,sqrt(2.*BRAKE_ACCEL*d.length()))
  # Follow the current segment, not the previous direction, near corners.
  var along=clampf(flat.dot(direction),0.,target_speed)
  var next_speed=move_toward(along,target_speed,(240. if dash_time>0. and not manual else DRIVE_ACCEL)*dt)
  if final_step:next_speed=minf(next_speed,d.length()/dt)
  flat=direction*next_speed
 var vertical:float=hero.velocity.y-22.*dt
 if swimming:
  var immersion:=.67 if flat.length_squared()>.04 else .91
  var float_y:=maxf(bottom+.025,surface-immersion)
  hero.floor_snap_length=0.
  vertical=clampf((float_y-hero.position.y)*12.,-3.5,4.0)
 else:hero.floor_snap_length=.35
 hero.velocity=flat+Vector3.UP*vertical
 hero.move_and_slide()
 var moved=Vector2(hero.position.x-before.x,hero.position.z-before.z).length()
 ranged_weapon.spear_step(moved)
 if sword_dash_pending and not manual and moved>.035:
  sword_dash_pending=false
  sword_dash_window=2.
  sword_dash_cd=6.
 if not manual and path.size()>0 and flat.length()>.35:
  stop_timer=stop_timer+dt if moved<flat.length()*dt*.15 else 0.
  if stop_timer>.4:
   stop_timer=0.
   if not repath_used:
    repath_used=true
    var retry=far_leg if far_travel and far_leg.is_finite() else command_goal if command_goal.is_finite() else Vector3(path.back().x,hero.position.y,path.back().y)
    route(retry)
   else:
    path.clear()
    chase=false
    stop_far_travel()
    panel.signal_kind=3
    panel.until=Time.get_ticks_msec()+650
 if moved>.0005:
  var delta=hero.position-before
  var heading=atan2(delta.x,delta.z)
  hero.rotation.y=lerp_angle(hero.rotation.y,heading,1.-exp(-18.*dt)) if facing_ready else heading
  facing_ready=true
 if swimming:
  hero_model.rotation.x=lerpf(hero_model.rotation.x,.62 if moved>.0005 else .10,minf(1.,dt*7.))
  SwimPose.play_water(anim,moved>.0005)
 else:
  hero_model.rotation.x=lerpf(hero_model.rotation.x,0.,minf(1.,dt*10.))
  if attack_time<=0 or anim.current_animation.begins_with("river/"):play(anim,("sprint" if sprint else "walk") if moved>.0005 else "idle")
 terrain.update(hero.position,camera_stream_point(),camera_stream_point(true))
 story.tick(dt)
 if crypt:
  terrain.reveal(hero.position)
  var zone_name:="Штольня" if mine.floor_id>0 else "Склеп"
  for part in terrain.get_node(zone_name).get_children():
   part.visible=terrain.sight(part.position) and not (part==gate and terrain.gate_open) and not str(part.name) in get_tree().get_meta("harvest",[])
  for light in terrain.get_children():
   if light is OmniLight3D:light.visible=terrain.sight(light.position)
 follow()
 for mob in enemies.duplicate():
  if not is_instance_valid(mob) or mob.is_queued_for_deletion():continue
  if mob is Wildlife:
   mob.hunt_tick(dt)
   if mob.visible and mob==target and chase and not ranged_weapon.active() and hero.position.distance_to(mob.position)<ranged_weapon.reach():
    cast_skill(0,not learned_skill(0))
   continue
  if story.is_shadow(mob):
   if mob.visible and mob==target and chase and mob.position.distance_to(hero.position)<1.9:cast_skill(0,not learned_skill(0))
   continue
  if mob.has_meta("storage_rat"):
   mine.tick_storage_rat(mob,dt)
   continue
  if mob.has_meta("actor"):
   var start_pos:Vector3=mob.position
   var moving=mob.name=="Гоблин2" and mob.position.distance_to(hero.position)>2.1
   mob.visible=terrain.sight(mob.position) if mine.floor_id>0 else mob.position.distance_to(hero.position)<32
   if mob.name.begins_with("Волк") and mob.visible:
    var home:Vector3=mob.get_meta("home")
    var teammate_count:=0
    var pack_alert:=false
    for other in enemies:
     if other==mob or not is_instance_valid(other) or not other.has_meta("animal_character") or other.position.distance_to(mob.position)>17.:continue
     teammate_count+=1
     var buddy:Dictionary=other.get_meta("animal_character")
     if hero.position.distance_to(other.position)<3.+float(buddy.alertness)*9. or float(other.get_meta("animal_alarm_until",0.))>sword_clock:pack_alert=true
    var mood:Dictionary=mob.get_meta("animal_character")
    var alarm:=maxf(0.,float(mob.get_meta("animal_alarm_until",0.))-sword_clock)
    var here:=Vector2(mob.position.x,mob.position.z)
    var hunter:=Vector2(hero.position.x,hero.position.z)
    var home_xz:=Vector2(home.x,home.z)
    var escape_dir:=AnimalBrain.escape(self,here,hunter,home_xz,AnimalBrain.leash(mood)) if alarm>0. or mob.position.distance_to(hero.position)<2. else Vector2.RIGHT
    var state:=AnimalBrain.decide(mood,mob.position.distance_to(hero.position),mob.position.distance_to(home),float(mob.get_meta("hp"))/float(mob.get_meta("max_hp")),alarm,teammate_count,pack_alert,animal_opponent_power(),escape_dir!=Vector2.ZERO)
    var hunt:=state==AnimalBrain.State.HUNT
    var flee:=state==AnimalBrain.State.FLEE
    var defend:=state==AnimalBrain.State.DEFEND
    var dest:Vector3=hero.position if hunt else (mob.position if defend else home)
    if flee:dest=mob.position+Vector3(escape_dir.x,0.,escape_dir.y)*2.2
    mob.set_meta("animal_attacking",hunt or defend)
    moving=mob.position.distance_to(dest)>(1.65 if hunt else .08) and clear_segment(Vector2(mob.position.x,mob.position.z),Vector2(dest.x,dest.z))
    if moving:
     mob.rotation.y=atan2(dest.x-mob.position.x,dest.z-mob.position.z)
     mob.position=mob.position.move_toward(dest,dt*(3.8 if hunt or flee else 1.3)*encounter_movement_factor(mob))
     mob.position.y=terrain.ground_y(mob.position.x,mob.position.z)
    play(mob.get_meta("actor"),("gallop" if hunt or flee else "walk") if moving else "idle")
   elif moving:
    var patrol=[Vector3(-108,0,-208),Vector3(-117,0,-211),Vector3(-123,0,-215),Vector3(-117,0,-211)]
    for i in patrol.size():patrol[i].y=terrain.ground_y(patrol[i].x,patrol[i].z)
    var step=mob.get_meta("step")
    var delta=patrol[step]-mob.position
    if delta.length()<.1:mob.set_meta("step",(step+1)%4)
    else:
     mob.rotation.y=atan2(delta.x,delta.z)
     mob.position=mob.position.move_toward(patrol[step],1.2*dt*encounter_movement_factor(mob))
   if not mob.name.begins_with("Волк"):play(mob.get_meta("actor"),"walk" if moving else "idle")
   mob.set_meta("ranged_moving",Vector2(mob.position.x-start_pos.x,mob.position.z-start_pos.z).length_squared()>.000001)
  if mob.name=="Босс" and mob.visible and mob.position.distance_to(hero.position)<8:
   if mob.get_meta("timer")<=0:
    mob.set_meta("dash",hero.position)
    mob.set_meta("timer",3.)
   if mob.has_meta("dash"):
    if mob.get_meta("timer")>2.:
     panel.danger=mob.get_meta("dash")
    else:
     var dest=mob.get_meta("dash")
     mob.position=mob.position.move_toward(dest,dt*11)
     if mob.position.distance_to(dest)<.2:
      mob.remove_meta("dash")
      panel.danger=null
      if hero.position.distance_to(dest)<1.8:
       take_hit({"physical":19.})
  mob.set_meta("timer",mob.get_meta("timer")-dt)
  if mob.visible and mob.position.distance_to(hero.position)<2.1:
   if mob==target and chase and not ranged_weapon.active():
    cast_skill(0,not learned_skill(0))
    if not enemies.has(mob):continue
   if is_instance_valid(mob) and mob.get_meta("animal_attacking",true) and mob.get_meta("timer")<=0. and (not mob.has_meta("animal_character") or sword_line_open(mob)):
    take_hit(Battle.skills[2])
    mob.set_meta("timer",1.)
 hud.text="%s · Перейти"%panel.key(4) if hero.position.distance_to(portal)<5 else target_status_text(target)
 if hud.text=="" and Time.get_ticks_msec()<hunt_notice_until:hud.text=hunt_notice
 if swimming:hud.text="Плавание · запас сил %d%%"%maxi(0,100-ceili(fatigue))
 if hud.text=="":hud.text=mine.prompt()
 if not crypt and hud.text=="":hud.text=conversation_prompt()
 if not crypt and hud.text=="":hud.text=east_cart.prompt(panel.key(4))
 if not crypt and hud.text=="":hud.text=story.prompt(panel.key(4))
 if not crypt and hud.text=="":
  var safe=hero.position.length()<=45 or hero.position.distance_to(Vector3(43,0,-185))<27
  hud.text=("Защищённая зона" if safe else "За пределами защиты")
 for o in loot:
  if o is FieldChest:
   if o.reachable(self):hud.text=o.prompt(panel.key(4))
   continue
  if o.visible and hero.position.distance_to(o.position)<2.4:
   hud.text="%s · Взять деревянные заготовки"%panel.key(4) if o.get_meta("resource_id","")=="wood" else "%s · Собрать"%panel.key(4)
 if crypt and mine.floor_id==0:
  for key:String in story.SEAL_KEYS:
   if crypt_seal_reachable(terrain.get_node_or_null("Склеп/"+key)):
    hud.text="Печать активирована · %d / 2"%seals.size() if seals.has(key) else "%s · Активировать печать"%panel.key(4)
  if hero.position.distance_to(gate.position)<5:hud.text="Врата открыты" if terrain.gate_open else "Печати  %d / 2"%seals.size()
 if crypt and mine.floor_id==0 and hud.text.is_empty():hud.text=story.crypt_tablet_prompt(panel.key(4))
 if weapon_id=="spear" and chase and ranged_weapon.combat_clock<ranged_weapon.spear_exhausted_until:
  hud.text="Мало выносливости для выпада"
 if book_until>Time.get_ticks_msec():hud.text=book_notice
 if panel.aim and panel.aim_id==Air.ID:hud.text=Air.NAME+" · ЛКМ по цели"
 elif panel.aim and panel.aim_id==Water.ID:hud.text="Водный импульс · ЛКМ по цели"
 elif air.clock<air.notice_until and not air.notice.is_empty():hud.text=air.notice
 elif is_instance_valid(target) and water.movement_factor(target)<1.:hud.text="Водный импульс · замедление"
 if hp<=0:hero_defeated()

func hero_defeated()->void:
 get_tree().change_scene_to_file("res://Сцены/Меню.tscn")

func drown()->void:
 # Count as a death; persist a safe Continue checkpoint, not a save on the riverbed.
 water_deaths+=1
 var safe:Vector3=terrain.safe_walk_start(last_bank if last_bank.is_finite() else hero.position)
 hero.position=Vector3(safe.x,terrain.ground_y(safe.x,safe.z)+.02,safe.z)
 hero.velocity=Vector3.ZERO
 fatigue=70.
 hp=max_hp()
 var saved:=save_session()
 hp=0.
 get_tree().set_meta("river_death_page",saved)
 hero_defeated()

# Read-only presentation: never names an enemy before its existing visibility permits it.
func target_display_name(mark:Node3D)->String:
 if not is_instance_valid(mark) or mark.is_queued_for_deletion() or mark not in enemies or not mark.is_visible_in_tree():return ""
 if crypt and not terrain.sight(mark.position):return ""
 if story.is_shadow(mark):return "Тень у корней"
 if story.is_story_boss(mark):return "Ратник без герба"
 var floor_id:=int(mark.get_meta("mine_enemy",0))
 if mine.LEVELS.has(floor_id):return str(mine.LEVELS[floor_id].enemy_name)
 var explicit:=str(mark.get_meta("combat_display_name",""))
 if not explicit.is_empty():return explicit
 if story.BARN_PAIR.has(mark.get_meta("encounter_id",&"")):return "Волк Волчьей кромки"
 var technical:=str(mark.name)
 if technical.begins_with("Волк"):return "Волк"
 if technical.begins_with("Гоблин"):return "Гоблин"
 if technical in ["Страж1","Страж2"]:return "Страж склепа" if crypt else "Страж"
 return "Противник"

func target_has_health(mark:Node3D)->bool:
 return not target_display_name(mark).is_empty() and not story.is_shadow(mark) and mark.has_meta("hp")

func target_status_text(mark:Node3D)->String:
 var title:=target_display_name(mark)
 if title.is_empty() or story.is_shadow(mark) or not mark.has_meta("hp"):return title
 return "%s · %d HP"%[title,mark.get_meta("hp")]

func animal_opponent_power()->float:
 return clampf(.43+(float(level)-1.)*.024+(max_hp()-100.)*.0015+(total_attr(0)-2)*.025-(1.-float(hp)/float(max_hp()))*.34,.12,.95)

func encounter_movement_factor(mob:Node3D)->float:
 return minf(ranged_weapon.movement_factor(mob),water.movement_factor(mob))

func visible_from(eye,pos):
 if eye.distance_to(pos)>12:return false
 var end=pos+Vector3.UP
 return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,end.direction_to(eye)*.45+end,1,[hero.get_rid()])).is_empty()


