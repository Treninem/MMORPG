extends SceneTree
var fails:=0
var baseline:=false
var world:Node
func _initialize():run.call_deferred()
func expect(found:bool,k:String)->bool:
 print("GRIP ","OK " if found else "FAIL ",k)
 if not found:fails+=1
 return found
func ticks(t:int):
 for i in t:await process_frame
func snap(n:String):
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 expect(img.get_size()==Vector2i(1280,720),n+" 1280×720")
 expect(img.save_jpg(OS.get_environment("RING_OUT").path_join(n+".jpg"),.90)==OK,"кадр записан: "+n)
func key(code:int):
 for state in [true,false]:
  var e:=InputEventKey.new()
  e.pressed=state
  e.keycode=code
  e.physical_keycode=code
  root.push_input(e,true)
func mouse(p:Vector2):
 for state in [true,false]:
  var e:=InputEventMouseButton.new()
  e.position=p
  e.global_position=p
  e.pressed=state
  e.button_index=MOUSE_BUTTON_LEFT
  root.push_input(e,true)
func drag(con:SubViewportContainer,dx:float):
 var p:=con.get_global_rect().get_center()
 var e:=InputEventMouseButton.new()
 e.position=p;e.global_position=p;e.pressed=true;e.button_index=MOUSE_BUTTON_LEFT
 root.push_input(e,true)
 var m:=InputEventMouseMotion.new()
 m.position=p+Vector2(dx,0.);m.global_position=m.position;m.relative=Vector2(dx,0.);m.button_mask=MOUSE_BUTTON_MASK_LEFT
 root.push_input(m,true)
 var release:=InputEventMouseButton.new()
 release.position=m.position;release.global_position=m.position;release.button_index=MOUSE_BUTTON_LEFT
 root.push_input(release,true)
func aim_close(cam:Camera3D,at:Vector3):
 var direction:=cam.global_basis.z
 cam.size=.38
 cam.global_position=at+direction*2.
 cam.look_at(at)
func measure(sk:Skeleton3D,blade:Node3D,phase:String):
 sk.force_update_all_bone_transforms()
 var inv:Transform3D=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("hand_r"))).affine_inverse()
 var at:Vector3=inv*(blade.global_transform*Vector3(0.,-.015,0.))
 var axis:Vector3=(inv.basis*blade.global_basis.y).normalized()
 var i:Vector3=(sk.get_bone_global_pose(sk.find_bone("hand_r")).affine_inverse()*sk.get_bone_global_pose(sk.find_bone("index_03_r"))).origin
 var p:Vector3=(sk.get_bone_global_pose(sk.find_bone("hand_r")).affine_inverse()*sk.get_bone_global_pose(sk.find_bone("pinky_03_r"))).origin
 var centre:Vector3=(i+p)*.5
 var dist:float=((centre-at)-axis*(centre-at).dot(axis)).length()
 print("GRIP_MEASURE ",phase," off_cm=",snappedf(dist*100.,.01)," dot_thumb=",snappedf(axis.dot((i-p).normalized()),.01))
 expect(dist>.060 if baseline else dist<.032,phase+" ось рукояти "+("вне" if baseline else "у")+" ладони")
 expect(axis.dot((i-p).normalized())<-.90 if baseline else axis.dot((i-p).normalized())>.95,phase+" направление рукояти")
func pose(player:AnimationPlayer,name:String,fraction:float):
 player.play(name);player.pause();player.seek(player.get_animation(name).length*fraction,true);player.advance(0)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 baseline="--baseline" in OS.get_cmdline_user_args()
 var pre:="before-" if baseline else "after-"
 DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-ui.cfg"))
 seed(312)
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 world=current_scene
 await ticks(15)
 var play:AnimationPlayer=world.hero_model.find_children("*","AnimationPlayer",true,false)[0]
 var sk:Skeleton3D=world.grip.get_parent()
 var held:Node3D=world.weapon.get_child(0)
 expect(world.weapon_id=="sword" and str(held.name).begins_with("Sword_Bronze"),"реальная бронзовая модель")
 key(KEY_I)
 await ticks(10)
 if not expect(world.panel.mode=="I","I открывает инвентарь"):quit(1);return
 var con:SubViewportContainer
 for c in world.panel.window.find_children("*","SubViewportContainer",true,false):
  if c.size.y>500.:con=c;break
 if not expect(con!=null,"стандартное 3D-превью персонажа"):quit(1);return
 var view:SubViewport=con.get_child(0)
 var preview_root:Node3D=view.get_child(0)
 var preview_cam:=view.get_camera_3d()
 var preview_sk:Skeleton3D=preview_root.find_children("*","Skeleton3D",true,false)[0]
 var preview_grip:BoneAttachment3D=preview_sk.find_children("*","BoneAttachment3D",true,false).filter(func(link):return link.bone_name=="hand_r")[0]
 var preview_held:Node3D=preview_grip.get_child(0)
 var preview_player:AnimationPlayer=preview_root.find_children("*","AnimationPlayer",true,false)[0]
 pose(preview_player,"Idle",.35)
 await ticks(2)
 measure(preview_sk,preview_held,"Preview Idle Male")
 expect(preview_held.transform.is_equal_approx(held.transform),"мир и инвентарь используют одну посадку")
 await snap(pre+"0-inventory")
 var rotate0:float=preview_root.rotation.y
 drag(con,47.)
 await ticks(2)
 expect(absf(preview_root.rotation.y-rotate0)>.1,"реальное перетаскивание ЛКМ поворачивает героя")
 measure(preview_sk,preview_held,"Preview drag")
 await snap(pre+"1-turned")
 aim_close(preview_cam,preview_grip.global_position+preview_grip.global_basis.y*.10)
 await snap(pre+"2-close")
 key(KEY_ESCAPE)
 await ticks(5)
 expect(world.panel.mode!="I","Esc закрыл окно")
 world.panel.close()
 var foe:Node3D
 for mob in world.enemies:
  if is_instance_valid(mob) and mob.get_meta("encounter_id","")==&"MOB-01-A":foe=mob;break
 if foe:
  foe.position=world.story.ground(Vector3(-42.,0.,-157.8))
  foe.set_meta("home",foe.position)
  foe.set_meta("timer",999.)
  world.hero.position=world.story.ground(foe.position+Vector3(1.7,0.,0.))+Vector3.UP*.02
  world.hero.velocity=Vector3.ZERO
  world.path.clear()
  world.follow()
  await ticks(3)
  mouse(world.cam.unproject_position(foe.position))
  await ticks(2)
  expect(world.target==foe and world.panel.assign[0]==0,"волк выбран ЛКМ, в первом слоте Удар")
  key(KEY_1)
  await ticks(2)
  expect(world.cooldowns[0]>0. and play.current_animation=="Sword_Attack","штатные ЛКМ и 1 вызывают реальную атаку")
  world.set_physics_process(false)
  world.panel.hide()
  world.cam.global_position=world.hero.global_position+Vector3(1.9,1.08,1.45)
  world.cam.size=2.65
  world.cam.look_at(world.hero.global_position+Vector3(0.,1.02,0.))
  pose(play,"Sword_Attack",.36)
  await ticks(2)
  measure(sk,held,"World Sword_Attack Male")
  await snap(pre+"3-attack")
  for phase in [.0,.25,.5,.75]:
   pose(play,"Walk",phase)
   await ticks(2)
   measure(sk,held,"World Walk Male %.2f"%phase)
 else: expect(false,"на карте есть настоящая цель для атаки")
 for sex in ["Female"]:
  var model=load("res://Ресурсы игры/Долина/"+sex+".gltf").instantiate()
  root.add_child(model)
  var skeleton:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
  var anim:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
  var grip:=BoneAttachment3D.new();skeleton.add_child(grip);grip.bone_name="hand_r"
  var replica:Node3D=load("res://Ресурсы игры/Долина/Sword_Bronze.gltf").instantiate()
  grip.add_child(replica)
  if baseline:replica.rotation.x=-PI/2.
  else:world.Profiles.mount_weapon(replica,"sword",true)
  for clip in ["Idle","Walk","Sword_Attack"]:
   for phase in [.0,.25,.50,.75]:
    pose(anim,clip,phase)
    await ticks(2)
    measure(skeleton,replica,sex+" "+clip+" %.2f"%phase)
  model.free()
 if not baseline:
  for id in ["blade","staff","bow","spear"]:
   var data:Dictionary=world.Profiles.WEAPONS[id]
   var dst:=Node3D.new()
   world.Profiles.mount_weapon(dst,id,false)
   expect(dst.position==Vector3.ZERO and dst.scale.is_equal_approx(Vector3.ONE*data.scale) and dst.rotation.is_equal_approx(data.get("angles",Vector3(-PI/2,0,0))),"старый хват и масштаб не менялись: "+id)
   dst.free()
 print("GRIP_FAIL ",fails)
 quit(fails)
