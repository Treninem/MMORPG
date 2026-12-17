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
 if DisplayServer.get_name()=="headless" or OS.get_environment("CRYPT_SCREEN").is_empty():return
 await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720),"1280×720 "+name)
 image.save_png(OS.get_environment("CRYPT_SCREEN").get_base_dir().path_join(name+".png"))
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
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var w=await fixture("Ранний визит",true)
 w=await crypt_enter(w)
 expect(w.crypt and w.mine.floor_id==0 and w.story.stage()=="M04","real early V01 traversal cannot admit M06")
 expect(not w.story.has_fact(&"crypt_entered") and w.seals.is_empty(),"mere arrival activates no seal")
 w=await fixture("Обратный порядок",true)
 w.bag["fiber"]=1
 expect(w.craft_item("ranger_hood"),"use actual crafted starter item to finish M04")
 await move_to(w,Vector3(-166.9,0,-242.3))
 expect(w.story.has_fact(&"m05_entry_resolved") and not w.story.has_fact(&"crypt_entered"),"M05 discovery alone not M06")
 w=await crypt_enter(w)
 expect(w.crypt and w.mine.floor_id==0 and w.story.stage()=="M06","actual V01 entry after M05 admits M06")
 await verify_no_flank(w)
 await move_to(w,Vector3(0,0,-37.4))
 verify_gate(w,false,"closed gate has physical collider")
 await snap("Склеп — 0 из 2")
 await seal(w,"Печать2")
 await seal(w,"Печать2")
 expect(w.seals==["Печать2"] and not w.terrain.gate_open,"same second seal twice only counts once")
 expect(w.story.has_fact(&"crypt_seal_b") and not w.story.has_fact(&"crypt_seal_a"),"only B persisted")
 w=await return_and_continue(w)
 expect(not w.crypt,"established Continue checkpoint still outside the crypt")
 w=await crypt_enter(w)
 expect(w.crypt and w.seals==["Печать2"] and not w.terrain.gate_open,"B survives Continue and re-entry")
 await seal(w,"Печать1")
 expect(w.seals.size()==2 and w.story.has_fact(&"crypt_gate_open"),"distinct A after B opens the same gate")
 await move_to(w,Vector3(0,0,-37.4))
 verify_gate(w,true,"after two seals gate collider is gone")
 await snap("Склеп — проход открыт")
 right_click(w,w.story.ground(Vector3(0,0,-44)))
 await physics_frames(155)
 expect(w.hero.position.z< -40.65,"actual RMB avatar crosses the opened gate")
 w=await return_and_continue(w)
 w=await crypt_enter(w)
 expect(w.seals.size()==2,"both persist after second Continue")
 verify_gate(w,true,"open gate restored without physical blockade")
 w=await fixture("Прямой порядок",true)
 w.bag["fiber"]=1
 w.craft_item("ranger_hood")
 w=await crypt_enter(w)
 expect(w.seals.is_empty(),"new hero has no inherited seals")
 await seal(w,"Печать1")
 expect(w.seals==["Печать1"] and not w.terrain.gate_open,"A first and gate stays shut")
 await seal(w,"Печать2")
 expect(w.seals.size()==2 and w.terrain.gate_open,"A then B also opens")
 expect(w.xp==0 and not w.story.has_fact(&"boss_defeated") and not w.story.has_fact(&"lore_previous_confirmed"),"no invented reward / boss / lore")
 # Recreate an older playable save by removing the new-game story bootstrap.
 var old=await main()
 old.create()
 old.entry.text="Старый герой"
 old.prepare_clothes()
 old.starter_page()
 old.apply_recommendations()
 old.enter(true)
 for key in [&"act_one_story",&"act_one_entry_pending"]:
  if has_meta(key):remove_meta(key)
 await scene_changed
 await physics_frames(12)
 w=current_scene
 w.bag["book_skill"]=1
 expect(not w.story.can_record,"legacy character has no inferred quest history")
 w=await crypt_enter(w)
 expect(not w.story.has_fact(&"crypt_entered") and w.seals.is_empty(),"old book does not grant entrance or seal facts")
 await seal(w,"Печать1")
 w=await return_and_continue(w)
 w=await crypt_enter(w)
 expect(w.bag.get("book_skill")==1 and w.seals==["Печать1"] and not w.story.has_fact(&"crypt_entered") and not w.story.has_fact(&"m05_entry_resolved"),"legacy Continue preserves legitimate seal and book without inventing M05 or admission")
 print("CRYPT_SEAL_FAIL ",failures)
 quit(failures)
