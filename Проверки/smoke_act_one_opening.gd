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
 if DisplayServer.get_name()=="headless" or OS.get_environment("TREE_FOCUS_SCREEN").is_empty():return
 await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720),"1280×720 "+name)
 image.save_png(OS.get_environment("TREE_FOCUS_SCREEN").get_base_dir().path_join(name+".png"))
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
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var menu=await main()
 var w=await new_hero(menu,"Старт пути")
 expect(w.story.has_fact(Story.PROLOGUE) and w.story.stage()=="M01","first interactive frame records prologue and opens M01")
 expect(not w.story.has_fact(Story.GATE_SEEN) and not w.story.has_fact(Story.SHADOW_REPULSED),"fresh facts start empty")
 right_click(w,w.story.ground(Vector3(0,0,-13)))
 await physics_frames(200)
 expect(w.hero.position.z< -9. and is_instance_valid(w.story.shadow),"real RMB follows first trail and spawns shadow")
 if not is_instance_valid(w.story.shadow):
  await move_to(w,Vector3(0,0,-16))
 expect(is_instance_valid(w.story.shadow),"shadow exists on trail")
 if not is_instance_valid(w.story.shadow):
  quit(1)
  return
 await snap("shadow")
 var near=Vector3(w.story.shadow.position)+Vector3(0,0,1.3)
 await move_to(w,near)
 right_click(w,w.story.shadow.position)
 await physics_frames(85)
 expect(w.story.has_fact(Story.SHADOW_REPULSED) and not is_instance_valid(w.story.shadow),"real RMB autoattack repulses shadow")
 expect(w.story.stage()=="M01","shadow alone does not open M02")
 await move_to(w,Story.GATE_POINT+Vector3(0,0,2.))
 expect(w.story.has_fact(Story.GATE_SEEN) and w.story.stage()=="M02","visible gate after shadow opens M02")
 await move_to(w,Story.ALTAR_POINT+Vector3(0,0,1.45))
 expect(w.story.at_altar(),"altar is reachable from public path")
 await snap("altar")
 interact()
 await physics_frames(3)
 expect(w.story.has_fact(Story.SAFE_REST_KNOWN) and w.story.stage()=="M03","E at altar advances independently of NPC schedule")
 expect(w.story.notice.contains("Игра сохранена"),"altar reports actual successful save")
 w=await return_and_continue(w)
 expect(w.story.has_fact(Story.SAFE_REST_KNOWN) and w.story.stage()=="M03","full state reloads through menu")
 await move_to(w,Story.SHADOW_POINT)
 expect(not is_instance_valid(w.story.shadow),"completed shadow cannot respawn")
 w.action(4)
 await scene_changed
 w=await new_hero(current_scene,"Ворота прежде тени")
 expect(w.story.stage()=="M01" and not w.story.has_fact(Story.SHADOW_REPULSED),"second hero does not inherit first save")
 await move_to(w,Story.GATE_POINT+Vector3(0,0,2.))
 expect(w.story.stage()=="M01" and w.story.has_fact(Story.GATE_SEEN) and not w.story.has_fact(Story.SHADOW_REPULSED),"gate first remembers location without skipping encounter")
 expect(w.story.prompt("E").contains("Вернись"),"gate-first route points back to the root")
 w=await return_and_continue(w)
 expect(w.story.stage()=="M01" and w.story.has_fact(Story.GATE_SEEN),"gate-first fact survives premature reload")
 await move_to(w,Story.SHADOW_POINT+Vector3(0,0,1.5))
 if is_instance_valid(w.story.shadow):right_click(w,w.story.shadow.position)
 await physics_frames(85)
 expect(w.story.stage()=="M02" and w.story.has_fact(Story.SHADOW_REPULSED),"gate-first route needs no return to the gate")
 w.action(4)
 await scene_changed
 var legacy_menu=current_scene
 var progress:Array=legacy_menu.cfg.get_value("session","progress")
 var starter_bag:Dictionary=legacy_menu.cfg.get_value("session","bag")
 starter_bag["herb"]=7
 progress[1]=19
 legacy_menu.cfg.erase_section_key("session",str(Story.SAVE_KEY))
 legacy_menu.cfg.set_value("session","progress",progress)
 legacy_menu.cfg.set_value("session","bag",starter_bag)
 legacy_menu.cfg.set_value("session","checkpoint",Vector3(12,0,-12))
 legacy_menu.cfg.set_value("session","custom_future_metadata","retain-me")
 legacy_menu.cfg.save(legacy_menu.settings_file)
 legacy_menu.start()
 legacy_menu.enter(false)
 await scene_changed
 await physics_frames(14)
 w=current_scene
 expect(w.points==19 and w.bag.herb==7 and absf(w.hero.position.x-12.)<.6,"legacy points, inventory and spawn preserved")
 expect(w.story.has_fact(Story.PROLOGUE) and w.story.stage()=="M01" and not w.story.has_fact(Story.GATE_SEEN),"legacy save adds versioned defaults without inferring completion")
 var stored=ConfigFile.new()
 stored.load("user://test-ui.cfg")
 expect(stored.get_value("session","custom_future_metadata","")=="retain-me","untouched session keys preserved")
 print("ACT_FAIL ",failures)
 quit(failures)
