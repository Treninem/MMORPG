extends SceneTree
var failures:=0
var world:Node3D
var graphical:=DisplayServer.get_name()!="headless"
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("MINE ", "OK " if found else "FAIL ",n)
 if not found:failures+=1
 return found
func mouse(p:Vector2,button:int):
 for state in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=button
  e.pressed=state
  e.position=p
  e.global_position=p
  e.button_mask=1<<(button-1) if state else 0
  root.push_input(e,true)
func key(code:int):
 var e:=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.pressed=true
 root.push_input(e,true)
func screen_point(point:Vector3)->Vector2:
 return world.cam.unproject_position(point)
func tick(frames:int):
 for i in frames:await physics_frame
func snap(name:String):
 if not graphical:return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 expect(img!=null and img.get_width()>=1280,"real 1280×720 capture "+name)
 if img!=null:img.save_png(OS.get_environment("TREE_FOCUS_SCREEN").get_base_dir().path_join(name+".png"))
func move(p:Vector3,tolerance:=.72)->bool:
 mouse(screen_point(p),MOUSE_BUTTON_RIGHT)
 for i in 200:
  await physics_frame
  if not is_instance_valid(world) or world!=current_scene:return false
  if Vector2(world.hero.position.x,world.hero.position.z).distance_to(Vector2(p.x,p.z))<tolerance:
   print("MINE WALK ",p," reached ",world.hero.position)
   return true
 print("MINE WALK blocked: ",p," at ",world.hero.position," target ",world.command_goal," cursor ",screen_point(p))
 return false
func use_marker(destination:int)->bool:
 var matches:Array=world.mine.markers.filter(func(m):return m.destination==destination)
 if matches.size()!=1:return false
 var point:Vector3=matches[0].point
 mouse(screen_point(point+Vector3.UP*1.25),MOUSE_BUTTON_LEFT)
 for i in 90:
  await process_frame
  if current_scene!=null and current_scene!=world and current_scene.get("mine")!=null:
   world=current_scene
   await tick(8)
   return world.mine.floor_id==destination
 return false
func button_for(n:Node,title:String)->Button:
 var candidates:=n.find_children("*","Button",true,false).filter(func(e):return e.text==title)
 return candidates[0] if not candidates.is_empty() else null
func menu_click(b:Button):
 if b==null:return
 if not graphical:
  # No native menu pointer in the headless driver; run the control's own action.
  b.pressed.emit()
  return
 b.grab_focus()
 for state in [true,false]:
  var event:=InputEventKey.new()
  event.physical_keycode=KEY_ENTER
  event.keycode=KEY_ENTER
  event.pressed=state
  root.push_input(event,true)
func fight(enemy_name:String)->bool:
 var candidates:Array=world.enemies.filter(func(m):return str(m.name)==enemy_name)
 if candidates.size()!=1:return false
 var foe:Node3D=candidates[0]
 if not foe.visible:
  await tick(8)
 var prev_hp:=float(foe.get_meta("hp"))
 for attempt in 42:
  if not is_instance_valid(foe) or not world.enemies.has(foe):
   print("MINE COMBAT defeated ",enemy_name," hero hp=",world.hp," xp=",world.xp)
   return true
  if current_scene!=world:return false
  if world.hp<63. and world.bottles>0:key(KEY_Z)
  if foe.visible:
   mouse(screen_point(foe.position+Vector3.UP*.15),MOUSE_BUTTON_RIGHT)
   key(KEY_1)
  await tick(24)
  if is_instance_valid(foe) and float(foe.get_meta("hp"))<prev_hp:
   prev_hp=foe.get_meta("hp")
   print("MINE COMBAT ",enemy_name," hp=",prev_hp," hero=",world.hp," target=",world.target==foe)
 print("MINE COMBAT blocked ",enemy_name," enemy=",prev_hp," hero=",world.hp," visible=",is_instance_valid(foe) and foe.visible)
 return false
func run():
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт штольни"
 m.prepare_starter()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 world=current_scene
 if not expect(world.get("mine")!=null,"world started and mine module loaded"):quit(1);return
 await tick(12)
 # Keep the traversal short; seed only the initial surface spot, outside interaction range.
 var sx:=-145.
 var sz:=-232.
 world.hero.position=Vector3(sx,world.terrain.ground_y(sx,sz)+.03,sz)
 await tick(12)
 expect(world.mine.floor_id==0 and world.mine.nearest().is_empty(),"outside interaction range")
 var entrance:Vector3=world.mine.markers[0].point
 mouse(screen_point(entrance+Vector3.UP*1.25),MOUSE_BUTTON_LEFT)
 await tick(12)
 expect(current_scene==world,"distant left-click does not teleport")
 var near:=Vector3(sx,world.terrain.ground_y(sx,-235.9),-235.9)
 if not expect(await move(near,.6),"walk up using real right click"):quit(1);return
 expect(world.mine.floor_id==0,"walking near mine does not auto-enter")
 if not await snap_ok("01-entrance"):return
 if not expect(await use_marker(1),"left-click visible entrance loads floor 1"):quit(1);return
 expect(world.crypt and world.terrain.get_node_or_null("Склеп")==null,"independent underground zone")
 var first_tiles:int=world.terrain.tiles.size()
 var first_enemy:String=str(world.enemies[0].name) if not world.enemies.is_empty() else ""
 expect(first_enemy=="СторожШтольни","first floor guard exists")
 var baseline_xp:int=world.xp
 var baseline_path:int=world.bag.get("book_path",0)
 var baseline_skill:int=world.bag.get("book_skill",0)
 await snap("02-first-room")
 for p:Vector3 in [Vector3(0,0,1),Vector3(0,0,-7),Vector3(6,0,-7),Vector3(6,0,-13),Vector3(6,0,-20),Vector3(10,0,-20)]:
  if not expect(await move(p),"walk across the first floor"):quit(1);return
  if p==Vector3(0,0,-7):
   await snap("02a-guard")
   if not expect(await fight(first_enemy),"actual attacks defeat the guard"):quit(1);return
   expect(world.mine.cleared.has(1) and world.xp==baseline_xp+36,"guard gives 36 XP once")
 await snap("03-first-descent")
 if not expect(await use_marker(2),"left-click descent loads floor 2"):quit(1);return
 expect(world.terrain.tiles.size()!=first_tiles and world.enemies.size()==1 and str(world.enemies[0].name)=="ВолкШтольни","distinct layout and wolf on second floor")
 await snap("04-second-room")
 expect(await move(Vector3(0,0,1)),"walk into the second route")
 expect(await move(Vector3(0,0,-3)),"reach the visibly different second chamber")
 await snap("05-second-wolf")
 if not expect(await fight("ВолкШтольни"),"actual attacks defeat the wolf"):quit(1);return
 expect(world.mine.cleared.has(2) and world.xp==baseline_xp+60,"wolf gives 24 XP once")
 expect(world.bag.get("book_path",0)==baseline_path and world.bag.get("book_skill",0)==baseline_skill,"mine enemies do not award crypt books")
 key(KEY_M)
 await tick(4)
 expect(world.panel.mode=="M" and world.map_area_key()=="mine_2","actual M map with separate floor key")
 await snap("06-second-map")
 world.panel.close()
 var hp:=int(world.hp)
 expect(world.save_session(),"save current mine floor")
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await tick(8)
 var play:=button_for(current_scene,"Играть")
 if not expect(play!=null,"continue menu after save"):quit(1);return
 menu_click(play)
 await tick(5)
 var resume:=button_for(current_scene,"Продолжить")
 if not expect(resume!=null,"real Continue button"):quit(1);return
 menu_click(resume)
 await scene_changed
 world=current_scene
 await tick(10)
 expect(world.mine.floor_id==2 and absi(int(world.hp)-hp)<=2,"restored actual second floor and health")
 expect(world.mine.explored.has("mine_1") and world.mine.explored.has("mine_2"),"separate floor discoveries persisted")
 expect(world.enemies.is_empty() and world.mine.cleared.has(2) and world.xp==baseline_xp+60,"Continue does not respawn the wolf or repeat XP")
 for p:Vector3 in [Vector3(0,0,1),Vector3(0,0,7)]:
  if not expect(await move(p),"walk back to staircase"):quit(1);return
 if not expect(await use_marker(1),"return from second floor to first"):quit(1);return
 expect(world.hero.position.z<-16 and world.hero.position.x>7,"arrives near correct reverse staircase")
 expect(world.enemies.is_empty() and world.mine.cleared.has(1) and world.xp==baseline_xp+60,"returning to floor one does not respawn the guard or repeat XP")
 for p:Vector3 in [Vector3(6,0,-19),Vector3(6,0,-13),Vector3(6,0,-7),Vector3(0,0,-7),Vector3(0,0,1),Vector3(0,0,3.8),Vector3(0,0,5.6)]:
  if not expect(await move(p),"walk back to the surface exit"):quit(1);return
 if not expect(await use_marker(0),"click surface exit returns to world"):quit(1);return
 expect(not world.crypt and world.hero.position.distance_to(Vector3(-145.,0,-235.6))<5.,"arrives outside the mine")
 await snap("07-surface-return")
 if not expect(await use_marker(1),"repeat mine entrance"):quit(1);return
 expect(world.enemies.is_empty() and world.xp==baseline_xp+60,"repeat entrance keeps guard defeated")
 for p:Vector3 in [Vector3(0,0,1),Vector3(0,0,-7),Vector3(6,0,-7),Vector3(6,0,-13),Vector3(6,0,-20),Vector3(10,0,-20)]:
  if not expect(await move(p),"repeat approach to descent"):quit(1);return
 if not expect(await use_marker(2),"repeat descent to second floor"):quit(1);return
 expect(world.enemies.is_empty() and world.xp==baseline_xp+60,"repeat descent keeps wolf defeated and never adds XP")
 expect(world.bag.get("book_path",0)==baseline_path and world.bag.get("book_skill",0)==baseline_skill,"repeat visits cannot grant crypt books")
 if not expect(await use_marker(1),"repeat return to floor one"):quit(1);return
 for p:Vector3 in [Vector3(6,0,-19),Vector3(6,0,-13),Vector3(6,0,-7),Vector3(0,0,-7),Vector3(0,0,1),Vector3(0,0,3.8),Vector3(0,0,5.6)]:
  if not expect(await move(p),"repeat walk back to the surface"):quit(1);return
 if not expect(await use_marker(0),"return surface again"):quit(1);return
 # Seed a position by the old entrance to regression-test its real interaction, not its approach here.
 world.hero.position=Vector3(-164.,world.terrain.ground_y(-164.,-244.),-244.)
 await tick(8)
 key(KEY_E)
 await scene_changed
 world=current_scene
 await tick(8)
 expect(world.mine.floor_id==0 and world.crypt and world.terrain.get_node_or_null("Склеп/Печать1")!=null and world.terrain.get_node_or_null("Склеп/Босс")!=null,"normal quest crypt stays intact")
 await snap("08-quest-crypt")
 key(KEY_E)
 await scene_changed
 world=current_scene
 await tick(6)
 expect(not world.crypt and world.mine.floor_id==0,"normal crypt exits using its original E binding")
 print("MINE_FAIL ",failures)
 quit(failures)
func snap_ok(name:String)->bool:
 await snap(name)
 return true
