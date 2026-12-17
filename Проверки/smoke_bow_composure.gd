extends SceneTree
const Story=preload("res://Код/НачалоПервогоАкта.gd")
var failures:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("ACT_CHECK ", "OK " if found else "FAIL ",n)
 if not found:failures+=1
func physics_frames(n:int):
 for i in n:await physics_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless" or OS.get_environment("M03_SCREEN").is_empty():return
 await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720),"1280×720 "+name)
 image.save_png(OS.get_environment("M03_SCREEN").get_base_dir().path_join(name+".png"))
func move_to(w,where:Vector3):
 w.hero.position=w.story.ground(where)+Vector3.UP*.04
 w.hero.velocity=Vector3.ZERO
 w.path.clear()
 w.chase=false
 w.target=null
 await physics_frames(6)
func main():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 return current_scene
func new_hero(menu,name:String):
 menu.create()
 menu.entry.text=name
 menu.prepare_clothes()
 menu.starter_page()
 menu.apply_recommendations()
 menu.enter(true)
 await scene_changed
 for i in 12:await physics_frame
 return current_scene
func right_click(w,game_pos:Vector3):
 var pos:Vector2=w.cam.unproject_position(game_pos)
 var scale=Vector2(root.size)/Vector2(1920.,1080.)
 var mouse=InputEventMouseButton.new()
 mouse.position=pos*scale
 mouse.global_position=pos*scale
 mouse.button_index=MOUSE_BUTTON_RIGHT
 mouse.pressed=true
 root.push_input(mouse)
func interact():
 var event:=InputEventKey.new()
 event.physical_keycode=KEY_E
 event.keycode=KEY_E
 event.pressed=true
 root.push_input(event,true)
func return_and_continue(w):
 w.action(4)
 await scene_changed
 var m=current_scene
 m.start()
 expect(m.screen=="continue","actual Continue page")
 m.enter(false)
 await scene_changed
 await physics_frames(12)
 return current_scene

func wolf(world,id:StringName)->Node3D:
 for mob in world.enemies:
  if is_instance_valid(mob) and mob.get_meta("encounter_id",&"")==id:return mob
 return null
func wait_for_kill(w,mob:Node3D,id:StringName):
 seed(2823)
 for tick in 600:
  if w.story.has_fact(id):
   print("BOW_BARN_HIT time=",tick/60.," after click; hero HP=",w.hp)
   return
  if w.hp<35. and w.bottles>0:w.action(2)
  await physics_frame
 print("BOW_BARN_TIMEOUT target remaining=",mob.get_meta("hp") if is_instance_valid(mob) else -1)
func key(value:int):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=value
 e.physical_keycode=value
 root.push_input(e,true)
func learn_old(w,target:int)->bool:
 for round in 12:
  if w.learned_skill(target):return true
  if w.can_learn(target):return w.learn_skill(target)
  for id:int in w.Branches.NODE:
   if w.Branches.NODE[id][5]==2 and w.Branches.NODE[id][4]<=2 and w.can_learn(id):w.learn_skill(id)
 return false
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var w=await new_hero(await main(),"Проверка кромки")
 var tree=w.Branches
 var counts=[0,0,0,0,0,0]
 for id:int in tree.NODE:
  if tree.is_live(id) and not tree.HYBRIDS.has(id):counts[tree.NODE[id][5]]+=1
 expect(tree.LIVE_COUNT==103 and counts==[16,20,18,10,18,18],"100 ordinary and 3 hybrids; sector counts "+str(counts))
 w.award_book(w.PATH_BOOK,"qa_bow")
 expect(w.unlock_sector(2),"correct path book unlocks bow")
 expect(tree.expanded_name(136)=="Тихий выстрел I" and tree.expanded_name(235)=="Тихий выстрел II" and tree.EXPANSION.NODE[136].slice(0,4)==[97,8,"bow_still_damage",1.] and tree.EXPANSION.NODE[235].slice(0,4)==[183,10,"bow_still_damage",1.],"new Russian labels preserve IDs, prerequisites, levels and effects")
 expect(not w.can_reach_skill(136),"early tree cannot bypass prerequisites")
 for i in 23:w.earn(w.next_xp())
 expect(learn_old(w,47),"ordinary bow path through stable IDs")
 for id in [65,67,97,99,100,138,139,183,136,140,234,235]:
  var points:int=w.skill_points
  expect(w.learn_skill(id) and w.skill_points==points-1,"legal, paid purchase "+str(id))
 w.bag["bow"]=1
 expect(w.set_weapon("bow") and is_equal_approx(w.ranged_weapon.reach(),12.8),"bow range now 12.8 m after all four ranks")
 expect(is_equal_approx(w.branch_bonus("bow_crit"),.015),"additional crit raises three learned ranks to 1.5 pp")
 if DisplayServer.get_name()!="headless":
  key(KEY_TAB)
  await process_frame
  var board=w.panel.skill_board
  board.focus_node(136,false)
  await process_frame
  var pos:Vector2=board.pos(136)*Vector2(root.size)/Vector2(1920.,1080.)
  for active in [true,false]:
   var mouse=InputEventMouseButton.new()
   mouse.position=pos
   mouse.global_position=pos
   mouse.button_index=MOUSE_BUTTON_LEFT
   mouse.pressed=active
   root.push_input(mouse)
  await process_frame
  expect(w.panel.selected==136 and is_instance_valid(w.panel.skill_card),"real click selects composure card")
  if w.panel.selected==136:await snap("Тихий выстрел I")
  key(KEY_TAB)
  if "--card-only" in OS.get_cmdline_user_args():quit(failures);return
 expect(w.set_weapon("sword"),"existing sword for prologue")
 await move_to(w,Vector3(0,0,-18))
 await physics_frames(15)
 var shadow=w.story.shadow
 if not is_instance_valid(shadow):quit(3);return
 await move_to(w,shadow.position+Vector3(0,0,1.3))
 right_click(w,shadow.position)
 await physics_frames(90)
 await move_to(w,Story.GATE_POINT+Vector3(0,0,2.))
 await move_to(w,Story.ALTAR_POINT+Vector3(0,0,1.45))
 interact()
 await physics_frames(3)
 expect(w.story.stage()=="M03","M03 starts via actual E after M01")
 await move_to(w,Vector3(-46,0,-175))
 await snap("M03 — Волчья кромка")
 if "--before" in OS.get_cmdline_user_args():quit();return
 var a:=wolf(w,&"MOB-01-A")
 var b:=wolf(w,&"MOB-01-B")
 expect(is_instance_valid(a) and is_instance_valid(b),"named scene has two distinct wolves")
 expect(a.visible and b.visible,"pack visible before attack")
 if not is_instance_valid(a) or not is_instance_valid(b):quit(1);return
 expect(not w.story.barn_member(w.hero) and not w.story.has_fact(&"barn_threat_resolved"),"non-member isn't evidence")
 expect(w.set_weapon("bow"),"equip saved bow via usual equipment logic")
 await move_to(w,a.position+Vector3(.1,0,1.3))
 w.cooldowns[0]=0.
 var r=w.ranged_weapon
 await physics_frames(70)
 expect(is_equal_approx(r.bow_stationary,1.),"one second stationary arms but cannot accumulate")
 w.hero.position.x+=.12
 await physics_frames(2)
 expect(r.bow_stationary<.1,"actual horizontal movement clears readiness")
 await physics_frames(70)
 seed(2823)
 w.follow()
 right_click(w,a.position)
 var shot:Dictionary={}
 for i in 40:
  if not r.flight.is_empty():
   shot=r.flight[0]
   break
  await physics_frame
 expect(not shot.is_empty() and shot.get("still_damage",0.)==2.,"two ranks applied once, at real arrow release")
 var baseline:float=a.get_meta("hp")
 var reference:Dictionary=shot.duplicate()
 reference.erase("still_damage")
 var actual:Dictionary=r.hit_packet(shot,a)
 var control:Dictionary=r.hit_packet(reference,a)
 expect(is_equal_approx(actual.packet.physical-control.packet.physical,2.) and is_equal_approx(r.bow_still_ready-r.combat_clock,5.),"impact packet gains exactly two and release started the five-second recharge")
 w.chase=false
 w.target=null
 await physics_frames(9)
 expect(a.get_meta("hp")<baseline,"actual M03 wolf receives the shot")
 await physics_frames(65)
 w.cooldowns[0]=0.
 w.follow()
 right_click(w,a.position)
 shot={}
 for i in 40:
  if not r.flight.is_empty():
   shot=r.flight[0]
   break
  await physics_frame
 expect(not shot.is_empty() and not shot.has("still_damage"),"second actual release during recharge carries no damage bonus")
 w.chase=false
 w.target=null
 await physics_frames(20)
 await move_to(w,a.position+Vector3(.1,0,1.3))
 w.hp=w.max_hp()
 w.cooldowns[0]=0.
 # Force a predictable miss after release, without changing the engine or target throughout the original hit.
 await physics_frames(68)
 r.bow_still_ready=r.combat_clock
 right_click(w,a.position)
 shot={}
 for i in 40:
  if not r.flight.is_empty():
   shot=r.flight[0]
   break
  await physics_frame
 expect(shot.get("still_damage",0.)==2.,"armed shot marks its own projectile")
 w.chase=false
 w.target=null
 var saved_origin:Vector3=a.position
 baseline=a.get_meta("hp")
 a.position+=Vector3(1.5,0,0)
 await physics_frames(12)
 expect(a.get_meta("hp")==baseline and r.bow_still_ready>r.combat_clock,"dodged projectile deals zero and does not refund its bonus")
 a.position=saved_origin
 var known:Array=w.learned.duplicate()
 w=await return_and_continue(w)
 expect(w.learned==known and w.weapon_id=="bow" and w.branch_bonus("bow_still_damage")==2.,"legally purchased IDs/equipment survive Continue")
 expect(w.ranged_weapon.bow_still_ready==0.,"combat timer does not save as a buff")
 print("COMPOSURE_FAIL ",failures)
 quit(failures)
