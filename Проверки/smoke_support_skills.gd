extends SceneTree
const B=preload("res://Код/Ветви.gd")
var fails:=0
func _initialize():run.call_deferred()
func ok(c:bool,s:String):
 print("SUPPORT ", "OK " if c else "FAIL ",s)
 if not c:fails+=1
func frames(n:int):
 for i in n:await physics_frame
func buy_old(w,target:int,sec:int)->bool:
 for _i in 12:
  if w.learned_skill(target):return w.tree_route().has(target)
  if w.can_learn(target):return w.learn_skill(target)
  for id:int in B.NODE:
   if B.NODE[id][5]==sec and not B.EXPANSION.NODE.has(id) and not B.HYBRIDS.has(id) and w.can_learn(id):w.learn_skill(id)
 return false
func key(id:int):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=id
 e.physical_keycode=id
 root.push_input(e,true)
func heal(w):
 var old:Array=w.panel.assign.duplicate()
 w.panel.assign[0]=5
 key(w.panel.keys[5])
 w.panel.assign=old
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 await frames(6)
 var w=current_scene
 var totals=[0,0,0,0,0,0]
 for id:int in B.NODE:
  if B.is_live(id) and not B.HYBRIDS.has(id):totals[B.NODE[id][5]]+=1
 ok(totals==[16,20,18,10,18,19] and B.LIVE_COUNT==104,"balanced closer: 101 ordinary plus 3 junctions "+str(totals))
 key(KEY_TAB)
 ok(w.panel.mode=="Tab","normal Tab opens the tree")
 key(KEY_TAB)
 ok(w.award_book(w.PATH_BOOK,"qa_support") and w.unlock_sector(3),"existing Path Book opens support")
 ok(w.award_book(w.PATH_BOOK,"qa_bow") and w.unlock_sector(2),"existing Path Book opens bow")
 ok(not w.can_reach_skill(72) and not w.can_reach_skill(104),"new hero cannot bypass prerequisites")
 for i in 24:w.earn(w.next_xp())
 ok(buy_old(w,49,3) and buy_old(w,5,3),"normal support purchases through the live route")
 ok(not w.can_reach_skill(104),"cannot skip personal barrier")
 var maxhp:float=w.max_hp()
 w.hp=maxhp-50.
 w.mp=w.max_mp()
 heal(w)
 ok(is_equal_approx(w.hp,maxhp-26.) and w.self_ward_hp==0.,"hotbar same 24 base healing with no ward before purchase")
 var points:int=w.skill_points
 ok(w.learn_skill(72) and w.skill_points==points-1,"personal barrier purchased without touching ally nodes")
 w.cooldowns[5]=0.
 w.hp=maxhp
 var mana:float=w.mp
 heal(w)
 ok(w.self_ward_hp==0. and w.self_ward_cd==0. and w.mp==mana,"full HP costs nothing and does not create a ward")
 ok(w.award_book(w.SKILL_BOOK,"qa_support_tome") and w.learn_skill(104,true) and w.skill_points==points-1,"skill book learns next connected self-heal without point spend")
 w.hp=maxhp-50.
 heal(w)
 ok(is_equal_approx(w.hp,maxhp-25.) and w.self_ward_hp==4. and w.self_ward_time==3.,"same hotbar now heals 25 and places 4 HP for three seconds")
 seed(2823)
 var after:float=w.hp
 w.take_hit({"true":2.})
 ok(is_equal_approx(w.hp,after) and is_equal_approx(w.self_ward_hp,2.),"battle consumes 2 from barrier, no HP damage")
 seed(2823)
 w.take_hit({"true":5.})
 ok(is_equal_approx(w.hp,after-3.) and w.self_ward_hp==0.,"remaining 2 absorbed, 3 damage goes to HP")
 w.cooldowns[5]=0.
 heal(w)
 ok(w.self_ward_hp==0. and w.self_ward_cd>0.,"hotbar cannot refresh the ward before its own cooldown")
 w.cd=0.
 w.bag["herb"]=1
 w.hp=maxhp-50.
 w.panel.use("herb")
 ok(is_equal_approx(w.hp,maxhp-38.) and w.self_ward_hp==0.,"herb unchanged and cannot apply barrier")
 await frames(490)
 w.hp=maxhp-50.
 w.cooldowns[5]=0.
 heal(w)
 ok(w.self_ward_hp==4.,"barrier reactivates after its intended cooldown")
 await frames(190)
 ok(w.self_ward_hp==0.,"unspent ward expires during real gameplay physics ticks")
 ok(not B.is_live(74) and not B.is_live(143) and not B.is_live(144) and not B.is_live(146) and not B.is_live(188),"ally-only and blocked deeper nodes remain project-only")
 ok(buy_old(w,47,2),"bow ordinary path")
 for id in [67,99,100,138,139,183]:
  ok(w.learn_skill(id),"learn connected bow node "+str(id))
 w.bag["bow"]=1
 ok(w.set_weapon("bow") and is_equal_approx(w.ranged_weapon.reach(),12.4),"additional .2 m range applied to equipped bow")
 var r=w.ranged_weapon
 key(KEY_TAB)
 w.panel.selected=72
 w.panel.update_tree_card()
 var labels:Array=w.panel.skill_card.find_children("*","Label",true,false).map(func(l):return l.text)
 ok(str(labels).contains("Личный заслон") and str(labels).contains("барьер 4 HP") and str(labels).contains("Откат 8 с"),"existing right-card shows the actual Russian title, amount, and cooldown")
 key(KEY_TAB)
 var mark:=Node3D.new()
 mark.name="ПроверочнаяЦель"
 w.add_child(mark)
 w.enemies.append(mark)
 mark.position=w.hero.position+Vector3(0,0,6)
 mark.set_meta("hp",2000.)
 mark.set_meta("armor",0.)
 mark.set_meta("timer",999.)
 var shot={"id":"bow","stats":{"crit":.05},"bonuses":{"bow_crit":w.branch_bonus("bow_crit"),"bow_damage":w.branch_bonus("bow_damage")},"release_distance":2.}
 var packet:Dictionary=r.hit_packet(shot,mark)
 ok(is_equal_approx(packet.stats.crit,.055) and is_equal_approx(packet.packet.physical,7.),"landed arrow uses +.5pp crit and +1 physical")
 var unlearned:Dictionary=r.hit_packet({"id":"spear","stats":{"crit":.05},"bonuses":shot.bonuses,"release_distance":2.},mark)
 ok(is_equal_approx(unlearned.stats.crit,.05) and is_equal_approx(unlearned.packet.physical,11.),"spear does not inherit arrow skill effects")
 w.follow()
 var attack=InputEventMouseButton.new()
 attack.position=w.cam.unproject_position(mark.position)
 attack.button_index=MOUSE_BUTTON_RIGHT
 attack.pressed=true
 seed(2823)
 w._unhandled_input(attack)
 await frames(70)
 ok(mark.get_meta("hp",2000.)<2000.,"normal right-click releases projectile and damages combat fixture")
 var chosen:Array=w.learned.duplicate()
 w.action(4)
 await scene_changed
 m=current_scene
 m.start()
 m.enter(false)
 await scene_changed
 await frames(6)
 w=current_scene
 ok(w.learned==chosen and w.weapon_id=="bow" and w.branch_bonus("self_heal")==1. and w.branch_bonus("bow_damage")==1.,"main menu Continue preserves skill IDs, stats and bow")
 ok(w.self_ward_hp==0.,"transient barrier is not reloaded as permanent saved armor")
 print("SUPPORT_FAIL ",fails)
 quit(fails)
