extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("SWORD_WALL ", "OK " if b else "FAIL ",t)
 if not b:failed+=1
 return b
func ticks(n:=2):
 for i in n:await physics_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless":return
 var p:=OS.get_environment("PROBE_SHOTS")
 if p.is_empty():return
 RenderingServer.force_draw()
 var image:=root.get_texture().get_image()
 ok(image.get_size()==Vector2i(1280,720) and image.save_png(p.path_join(name+".png"))==OK,"кадр 1280×720 "+name)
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
 if ok(c!=null,"UI "+t):mouse(c.get_global_rect().get_center())
 await ticks()
const POST:=Vector3(-6.,0.,-7.)
const HERO_SIDE:=Vector3(-6.93,0.,-7.)
const ENEMY_SIDE:=Vector3(-5.04,0.,-7.)
func near(a:float,b:float)->bool:return absf(a-b)<.00015
func pose(pos:Vector3):
 w.hero.position=w.story.ground(pos)+Vector3.UP*.02
 w.hero.velocity=Vector3.ZERO
 w.path.clear()
 w.target=null
 w.chase=false
func camera_click(pos:Vector3,button:=MOUSE_BUTTON_LEFT):
 w.follow()
 mouse(w.cam.unproject_position(pos),button)
func post_pick(mark:Node3D)->Dictionary:
 var start:Vector3=w.hero.global_position+Vector3.UP
 var finish:Vector3=mark.global_position+Vector3.UP
 var ray:=PhysicsRayQueryParameters3D.create(start,finish,1,[w.hero.get_rid()])
 return w.get_world_3d().direct_space_state.intersect_ray(ray)
func pose_fixture(mark:Node3D):
 mark.position=ENEMY_SIDE
 mark.set_meta("timer",999.)
 mark.set_meta("hp",64.)
 pose(HERO_SIDE)
 await ticks(6)
func run():
 var args:=OS.get_cmdline_user_args()
 if "--test-ui" not in args or FileAccess.file_exists("user://test-ui.cfg"):quit(90);return
 var on:bool="--candidate" in args
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks()
 var m=current_scene
 if DisplayServer.get_name()!="headless":
  m.cfg.set_value("game","scale",.60)
  m.cfg.set_value("game","range",55)
  m.apply()
 await click(m,"Новая игра")
 m.entry.text="Меч и опора"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(91);return
 var marker:Vector2=w.mine.ENTRY
 pose(Vector3(marker.x,0.,marker.y+2.))
 await ticks(12)
 if not ok(w.mine.markers.size()>0,"настоящая дверь штольни в мире"):quit(92);return
 var point:Vector3=w.mine.markers[0].point
 camera_click(point+Vector3.UP*1.25)
 await ticks(15)
 w=current_scene
 if not ok(w.mine.floor_id==1 and w.enemies.size()==1,"реальный ЛКМ ввёл на первый этаж"):quit(93);return
 var guard:Node3D=w.enemies[0]
 await pose_fixture(guard)
 var contact:=post_pick(guard)
 var node:Node=contact.get("collider")
 var horizontal:=Vector2(w.hero.position.x,w.hero.position.z).distance_to(Vector2(guard.position.x,guard.position.z))
 var real_post:bool=is_instance_valid(node) and node is StaticBody3D and node.get_children().any(func(child):return child is CollisionShape3D and child.shape is BoxShape3D and near(child.shape.size.x,.8)) and node.position.distance_to(POST+Vector3.UP*2.)<.08
 print("SWORD_WALL FIXTURE ",w.hero.position," ↔ ",guard.position," horizontal ",horizontal," collision ",contact)
 if not ok(real_post and horizontal<2.1 and horizontal<w.skill_range(0) and guard.visible and w.terrain.sight(guard.position),"непрозрачная штатная опора, оба на полу и видимы, дистанция удара"):quit(94);return
 var start_hp:float=guard.get_meta("hp")
 var old_mp:float=w.mp
 var old_cd:float=w.cooldowns[0]
 var old_pose:float=w.attack_time
 await snap("01-before")
 seed(1235)
 key(KEY_1)
 var loss:float=start_hp-float(guard.get_meta("hp"))
 print("SWORD_WALL DIRECT LOSS ",loss," CD ",w.cooldowns[0]," ATTACK ",w.attack_time)
 ok(w.target==guard,"штатная 1 выбрала настоящего сторожа")
 if on:ok(near(loss,0.) and near(w.mp,old_mp) and near(w.cooldowns[0],old_cd) and near(w.attack_time,old_pose),"1 через опору не тратит ресурс, не замахивается и не наносит урон")
 else:ok(loss>0. and w.cooldowns[0]>0.,"баг воспроизведён: 1 наносит урон через настоящую опору")
 w.panel.next_ui=0
 await ticks(3)
 await snap("02-after")
 if not on:
  print("SWORD_WALL_BASE_FAIL ",failed)
  quit(failed)
  return
 await pose_fixture(guard)
 w.sword_correction_until=w.sword_clock+3.
 var charge:float=w.sword_correction_until
 var cd:float=w.sword_correction_ready_at
 seed(11)
 key(KEY_1)
 ok(near(w.sword_correction_until,charge) and near(w.sword_correction_ready_at,cd),"закрытый удар не тратит и не перезапускает уже заряженный 82")
 w.sword_correction_until=0.
 camera_click(guard.position+Vector3.UP*.1,MOUSE_BUTTON_RIGHT)
 var blocked_path:Array=w.path.duplicate()
 ok(w.target==guard and w.chase and blocked_path.size()>=2,"ПКМ строит исходный маршрут вокруг столба, не прямой проход")
 var before_xz:=Vector2(w.hero.position.x,w.hero.position.z)
 var traveled:=0.
 var later_loss:=0.
 var first_clear:=false
 for j in 128:
  await physics_frame
  var xz:=Vector2(w.hero.position.x,w.hero.position.z)
  traveled=maxf(traveled,absf(xz.y-before_xz.y))
  if post_pick(guard).is_empty():first_clear=true
  later_loss=start_hp-float(guard.get_meta("hp"))
  if later_loss>0.:break
 ok(later_loss>0. and first_clear and traveled>.35,"после реального обхода был обычный урон, не сквозь опору")
 print("SWORD_WALL APPROACH path ",blocked_path," detour ",traveled," damage ",later_loss)
 w.chase=false
 w.path.clear()
 if "--visual-only" in args:
  print("SWORD_WALL_VISUAL_FAIL ",failed)
  quit(failed)
  return
 await ticks(52)
 pose(guard.position+Vector3(1.7,0.,0.))
 guard.set_meta("hp",64.)
 await ticks(5)
 ok(post_pick(guard).is_empty(),"открытая цель без преграды перед мечом")
 seed(1235)
 key(KEY_1)
 ok(float(guard.get_meta("hp"))<64.,"прямая открытая атака по-прежнему наносит урон")
 key(KEY_ESCAPE)
 await ticks()
 await click(w,"В главное меню")
 await click(w,"Да")
 await ticks(12)
 m=current_scene
 await click(m,"Играть")
 await click(m,"Продолжить")
 await ticks(16)
 w=current_scene
 if not ok(w.mine.floor_id==1 and w.enemies.size()==1 and w.weapon_id=="sword","Continue восстановил этаж и оружие"):quit(95);return
 guard=w.enemies[0]
 await pose_fixture(guard)
 seed(1235)
 key(KEY_1)
 ok(near(float(guard.get_meta("hp")),64.) and near(w.cooldowns[0],0.),"после Continue стойка по-прежнему закрывает удар")
 print("SWORD_WALL_FAIL ",failed)
 quit(failed)
