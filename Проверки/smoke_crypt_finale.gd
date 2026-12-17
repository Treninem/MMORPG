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
 if DisplayServer.get_name()=="headless" or OS.get_environment("FINALE_SCREEN").is_empty():return
 await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720),"1280×720 "+name)
 image.save_png(OS.get_environment("FINALE_SCREEN").get_base_dir().path_join(name+".png"))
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

func fixture(name:String,after_barn:bool):
 var m=await main()
 m.create()
 m.entry.text=name
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 # M01/M02 are covered by smoke_act_one_opening. Seed exactly their persisted outcome here.
 set_meta("act_one_story",{"version":1,"prologue_done":true,"gate_seen":true,"intro_shadow_repulsed":true,"safe_rest_known":true})
 if after_barn:get_meta("act_one_story")["barn_threat_resolved"]=true
 await scene_changed
 await physics_frames(12)
 return current_scene
func changed_from(previous):
 for i in 120:
  await process_frame
  if current_scene!=null and current_scene!=previous:
   await physics_frames(12)
   return current_scene
 return previous

func crypt_enter(w):
 await move_to(w,Vector3(-166.9,0,-242.3))
 interact()
 return await changed_from(w)
func verify_gate(w,opened:bool,n:String):
 var state=w.get_world_3d().direct_space_state
 var query=PhysicsRayQueryParameters3D.create(Vector3(0,-.7,-38.7),Vector3(0,-.7,-42.),1,[w.hero.get_rid()])
 var hit=not state.intersect_ray(query).is_empty()
 expect(w.terrain.gate_open==opened and hit!=opened,n)
func verify_no_flank(w):
 var target:=Vector3(0,-3.3,-46)
 for point in [Vector3(0,0,-37),Vector3(14,0,-34),Vector3(-15,0,-34)]:
  await move_to(w,point)
  w.route(target)
  var reaches:bool=not w.path.is_empty() and Vector2(w.path.back()).distance_to(Vector2(0,-46))<.8
  expect(not reaches,"closed gate cannot be pathfound around from "+str(point))
func seal(w,key:String):
 var point:Vector3=w.terrain.get_node("Склеп/"+key).position
 await move_to(w,point+Vector3(0,0,1.3))
 expect(w.crypt_seal_reachable(w.terrain.get_node("Склеп/"+key)),"reach real "+key)
 interact()
 await physics_frames(6)

func spell(id:int):
 var e=InputEventKey.new()
 e.keycode=id
 e.physical_keycode=id
 e.pressed=true
 root.push_input(e,true)
func boss(w)->Node3D:
 return w.terrain.get_node_or_null("Склеп/Босс")
func menu_begin():
 var w=await fixture("Ратник и плита",true)
 w.bag["fiber"]=1
 expect(w.craft_item("ranger_hood"),"start from actual M04 recipe")
 w=await crypt_enter(w)
 expect(w.crypt and w.mine.floor_id==0 and w.story.stage()=="M06","actual V01 after M05")
 await seal(w,"Печать1")
 await seal(w,"Печать2")
 return w
func show_tablet(w,expect_open:bool):
 await move_to(w,Vector3(4.5,0,-60.65))
 expect(w.story.at_crypt_tablet(),"same physical tablet location")
 interact()
 await physics_frames(6)
 expect((w.panel.mode=="crypt_tablet")==expect_open,"tablet opened=%s"%expect_open)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var w=await menu_begin()
 w.bag["book_skill"]=1
 expect(is_instance_valid(boss(w)) and not w.story.has_fact(&"boss_defeated"),"normal scene and an old book does not prove a boss kill")
 await show_tablet(w,false)
 expect(w.story.stage()=="M06" and not w.story.has_fact(&"lore_previous_confirmed"),"even E beside tablet before victory cannot grant L03")
 # Deterministic near-defeat setup: only a real incoming boss hit may end the attempt.
 var foe:Node3D=boss(w)
 await move_to(w,Vector3(foe.position.x,0,foe.position.z+1.35))
 w.hp=1.
 w.target=null
 w.chase=false
 seed(5251)
 var lost=w
 for i in 600:
  await physics_frame
  if current_scene!=null and current_scene!=w:
   lost=current_scene
   break
  if i%120==0:
   print("BOSS_LOSS hp=",w.hp," visible=",foe.visible," dist=",w.hero.position.distance_to(foe.position)," timer=",foe.get_meta("timer")," tracked=",w.enemies.has(foe))
 expect(lost!=w and lost.has_method("enter"),"real boss hit defeats player")
 if lost==w or not lost.has_method("enter"):quit(20);return
 lost.start()
 lost.enter(false)
 await scene_changed
 await physics_frames(12)
 w=current_scene
 w=await crypt_enter(w)
 expect(is_instance_valid(boss(w)) and not w.story.has_fact(&"boss_defeated"),"after loss/Continue boss still lives, victory uncredited")
 # Use existing once-only sources: a previously claimed skill book must not be added again.
 var fresh_reward:bool="--fresh-reward" in OS.get_cmdline_user_args()
 if not fresh_reward:
  w.bag["book_skill"]=1
  w.bag["_tome_crypt_boss"]=1
 w.save_session()
 var before_skill:int=w.bag.get("book_skill",0)
 var before_path:int=w.bag.get("book_path",0)
 foe=boss(w)
 var before_hp:float=foe.get_meta("hp")
 await move_to(w,Vector3(foe.position.x,0,foe.position.z+1.35))
 for i in 45:
  if not is_instance_valid(foe) or not w.enemies.has(foe):break
  if current_scene!=w:expect(false,"hero survived fight");quit(21);return
  # The same right mouse target and normal player abilities used in play.
  if w.hp<65. and w.bottles>0:w.action(2)
  right_click(w,foe.position)
  spell(KEY_1)
  await physics_frames(22)
 expect(before_hp==145. and not is_instance_valid(boss(w)) and w.story.has_fact(&"boss_defeated"),"real combat defeats full-HP authentic boss and saves fact")
 expect(w.bag.get("book_skill",0)==before_skill+int(fresh_reward) and w.bag.get("book_path",0)==before_path+1,"both fresh books granted exactly once" if fresh_reward else "one old skill reward untouched, only missing path book granted")
 expect(w.bag.get("_tome_crypt_boss",0)==1 and w.bag.get("_tome_crypt_boss_path",0)==1,"existing two reward source IDs remain unique")
 expect(w.story.stage()=="M06" and not w.story.has_fact(&"lore_previous_confirmed"),"victory alone leaves act open")
 w=await return_and_continue(w)
 w=await crypt_enter(w)
 expect(w.crypt and not is_instance_valid(boss(w)) and w.story.has_fact(&"boss_defeated"),"ordinary re-entry after Continue does not respawn defeated boss")
 await show_tablet(w,true)
 var found:=false
 for label in w.panel.window.find_children("*","Label",true,false):
  if label.text=="«Я тоже пришёл из-за края. Не верь долине, когда она спокоится»":found=true
 expect(found and w.story.stage()=="ACT_I_DONE","actual E reads canonical quote and closes act after both facts")
 await snap("Склеп — надпись")
 var after:Dictionary=w.bag.duplicate()
 var reward_progress=[w.xp,w.level,w.points,w.skill_points]
 w.panel.close()
 await show_tablet(w,true)
 expect(w.bag==after and [w.xp,w.level,w.points,w.skill_points]==reward_progress,"rereading does not grant any additional book or XP")
 w.panel.close()
 w=await return_and_continue(w)
 expect(w.story.stage()=="ACT_I_DONE" and w.story.has_fact(&"boss_defeated") and w.story.has_fact(&"lore_previous_confirmed"),"both independent completion facts persist through Continue")
 expect(w.bag==after,"stored rewards remain exactly the same")
 print("CRYPT_FINALE_FAIL ",failures)
 quit(failures)
