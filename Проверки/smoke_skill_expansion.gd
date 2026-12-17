extends SceneTree
const Branches=preload("res://Код/Ветви.gd")
const Profiles=preload("res://Код/Профили.gd")
var failures:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("SKILLS ", "OK " if found else "FAIL ",n)
 if not found:failures+=1
func physics_frames(n:int):
 for i in n:await physics_frame
func tab():
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=KEY_TAB
 e.physical_keycode=KEY_TAB
 root.push_input(e,true)
func metric(world,key:String)->float:
 match key:
  "spell_range":return world.skill_range(1)
  "spell_saving":return -world.skill_mana_cost(1)/Profiles.MANA[1]
  "mana_reserve":return world.max_mp()
  "armor":return world.armor_value()
  "guard_time":
   world.cooldowns[3]=0.
   world.cast_skill(3)
   return world.guard_time
  "guard_cooldown":return -world.skill_cooldown(3)
  "sword_crit":return world.attack_stats(0).crit
  "sword_damage":return world.sword_packet(false,false,false)[0].weapon.physical
 return -999.
func buy_old(world,target:int)->bool:
 if world.learned_skill(target):return world.tree_route().has(target)
 var sector:int=Branches.NODE[target][5]
 for round_index in 20:
  if world.learned_skill(target):return world.tree_route().has(target)
  if world.can_learn(target):return world.learn_skill(target)
  var bought:=false
  for i:int in Branches.NODE:
   if Branches.NODE[i][5]!=sector or Branches.EXPANSION.NODE.has(i) or Branches.HYBRIDS.has(i):continue
   if world.can_learn(i):bought=world.learn_skill(i) or bought
  if not bought:return false
 return false
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var menu=current_scene
 menu.create()
 menu.entry.text="Следопыт"
 menu.prepare_clothes()
 menu.starter_page()
 menu.apply_recommendations()
 menu.enter(true)
 await scene_changed
 await physics_frames(6)
 var world=current_scene
 var totals=[0,0,0,0,0,0]
 for id:int in Branches.NODE:
  if Branches.is_live(id) and not Branches.HYBRIDS.has(id):totals[Branches.NODE[id][5]]+=1
 expect(Branches.LIVE_COUNT==69 and totals==[14,19,3,8,7,15],"69 live including 3 existing hybrids; sectors "+str(totals))
 expect(world.skill_points==2 and Profiles.ACTIVE.size()==5 and not world.can_reach_skill(15),"fresh entry has no free purchases or new slots")
 tab()
 await process_frame
 world.panel.choose_skill(15)
 var labels:Array=world.panel.skill_card.find_children("*","Label",true,false).map(func(l):return l.text)
 expect(labels.has(Branches.expanded_name(15)), "expansion card shows actual name")
 expect(labels.has(Branches.expanded_detail(15)), "expansion card shows real spell-range value")
 expect(labels.any(func(l):return Branches.expanded_requirement(15) in l), "expansion card shows prerequisite and level")
 expect(world.panel.mode=="Tab","real Tab opens existing playable tree")
 tab()
 await process_frame
 expect(world.award_book(world.PATH_BOOK,"first_chest") and world.unlock_sector(0),"existing path book consumes one copy")
 expect(world.award_book(world.PATH_BOOK,"crypt_boss_path") and world.unlock_sector(5),"existing path book opens other sector without altering flags")
 expect(world.award_book(world.SKILL_BOOK,"crypt_boss") and not world.can_read_skill(15) and world.bag[world.SKILL_BOOK]==1,"skill book cannot bypass hero level or dependency")
 var new_ids:Array=Branches.EXPANSION.NODE.keys()
 var logged={}
 for id:int in new_ids:
  var row:Array=Branches.EXPANSION.NODE[id]
  var requirement:int=row[0]
  expect(Branches.NODE[id][5]==Branches.NODE[requirement][5] and requirement in Branches.all_links(id),"preserved graph edge "+str(id))
  for j in 35:
   if world.level>=maxi(row[1],5) and world.skill_points>=14:break
   world.earn(world.next_xp())
  if not Branches.EXPANSION.NODE.has(requirement):
   expect(buy_old(world,requirement),"genuine path prerequisite "+str(requirement))
  expect(world.can_reach_skill(id) and not Branches.expanded_detail(id).is_empty(),"reachable and described "+str(id))
  var key:String=row[2]
  var before:=metric(world,key)
  var points:int=world.skill_points
  var books:int=world.bag[world.SKILL_BOOK]
  expect(world.learn_skill(id,id==15),"purchase "+str(id))
  expect(world.skill_points==points-(0 if id==15 else 1) and world.bag[world.SKILL_BOOK]==books-(1 if id==15 else 0),"single cost "+str(id))
  expect(is_equal_approx(metric(world,key)-before,row[3]),"actual effect "+str(id)+" "+key+" "+str(metric(world,key)-before))
  logged[key]=true
 expect(logged.size()==8,"all eight separate mechanic channels proved")
 expect(world.attack_stats(0).crit>world.attack_stats(1).crit and is_equal_approx(world.attack_stats(0).crit-world.attack_stats(1).crit,.01),"sword crit applies only to actual sword role")
 var old_load:Array=world.learned.duplicate()
 var old_mana:float=world.max_mp()
 world.action(4)
 await scene_changed
 menu=current_scene
 menu.start()
 menu.enter(false)
 await scene_changed
 await physics_frames(5)
 world=current_scene
 expect(world.learned==old_load and world.max_mp()==old_mana,"new IDs, equipped weapon and derived effects reload from existing save")
 print("SKILLS_FAIL ",failures)
 quit(failures)
