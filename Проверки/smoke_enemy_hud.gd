extends SceneTree
var w:Node3D
var failed:=0
func _initialize():run.call_deferred()
func ok(test:bool,what:String)->bool:
 print("ENEMY_HUD ", "OK " if test else "FAIL ",what)
 if not test:failed+=1
 return test
func ticks(n:=2):
 for i in n:await physics_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless":return
 var p:=OS.get_environment("PROBE_SHOTS")
 if p.is_empty():return
 RenderingServer.force_draw()
 var image:=root.get_texture().get_image()
 ok(image.save_png(p.path_join(name+".png"))==OK,"кадр %s %s"%[name,image.get_size()])
func pose(x:Vector3):
 w.hero.position=Vector3(x.x,w.terrain.ground_y(x.x,x.z)+.02,x.z)
 w.hero.velocity=Vector3.ZERO
 w.path.clear()
 w.target=null
 w.chase=false
func update_hud():
 w.panel.next_ui=0
 await ticks(2)
func click_world(mark:Node3D):
 var rat:bool=mark.has_meta("storage_rat")
 var at:Vector2=w.cam.unproject_position(mark.position+(Vector3.UP*.15 if rat else Vector3.ZERO))
 if w.mine.floor_id>0 and not rat:
  var best:=INF
  var selected:=at
  var ceiling:=.55 if mark.has_meta("storage_rat") else 1.65
  for x in range(-48,49,6):
   for y in range(-60,61,6):
    var pixel:=at+Vector2(x,y)
    var origin:Vector3=w.cam.project_ray_origin(pixel)
    var ray:=PhysicsRayQueryParameters3D.create(origin,origin+w.cam.project_ray_normal(pixel)*80.,1,[w.hero.get_rid()])
    var contact:=w.get_world_3d().direct_space_state.intersect_ray(ray)
    if contact.is_empty():continue
    var err:float=contact.position.distance_to(mark.position)
    if err<best and err<ceiling:
     best=err
     selected=pixel
  print("ENEMY_HUD MINE ray ",best," visible ",mark.visible," sight ",w.terrain.sight(mark.position))
  at=selected
 for pressed in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_RIGHT if rat else MOUSE_BUTTON_LEFT
  e.pressed=pressed
  e.position=at
  e.global_position=at
  root.push_input(e,true)
 await update_hud()
func enemy(id:StringName)->Node3D:
 for mob in w.enemies:
  if is_instance_valid(mob) and mob.get_meta("encounter_id","")==id:return mob
 return null
func held(token:String)->bool:
 return token in w.panel.status.text and token in w.hud.text
func check_width(text:String)->bool:
 var font:=w.panel.status.get_theme_font("font") as Font
 var fsize:int=w.panel.status.get_theme_font_size("font_size")
 return font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1.,fsize).x<=w.panel.status.size.x
func run():
 var args:=OS.get_cmdline_user_args()
 if "--test-ui" not in args or FileAccess.file_exists("user://test-ui.cfg"):quit(90);return
 var kind:="wolf"
 for a in args:
  if a.begins_with("--case="):kind=a.trim_prefix("--case=")
 var current:bool="--candidate" in args
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 set_meta("model","Male")
 set_meta("class_id","knight")
 if kind=="wolf":set_meta("act_one_entry_pending",true)
 set_meta("range",55)
 set_meta("shadows",false)
 root.scaling_3d_scale=.60
 var file:="res://Сцены/Мир.tscn"
 if kind=="boss":set_meta("crypt",true)
 if kind.begins_with("mine"):
  var id:=int(kind.trim_prefix("mine"))
  set_meta("mine_floor",id)
  file="res://Сцены/Подземелья/Штольня_%d.tscn"%id
 if kind=="ooze":file="res://Сцены/Грот.tscn"
 change_scene_to_file(file)
 await scene_changed
 w=current_scene
 await ticks(10)
 var mark:Node3D
 var expected:=""
 if kind=="wolf":
  pose(Vector3(-48.,0.,-163.))
  await ticks(14)
  mark=enemy(&"MOB-01-A")
  if not ok(is_instance_valid(mark),"реальный амбарный волк"):quit(91);return
  mark.position=Vector3(-42.,w.terrain.ground_y(-42.,-157.8),-157.8)
  pose(Vector3(-37.8,0.,-157.0))
  expected="Волк Волчьей кромки"
 elif kind=="boss":
  mark=w.terrain.get_node_or_null("Склеп/Босс") as Node3D
  if not ok(is_instance_valid(mark),"реальный Ратник"):quit(92);return
  w.target=mark
  await update_hud()
  if current:ok(w.panel.status.text.is_empty() and not ("Ратник" in w.hud.text) and not w.target_has_health(mark),"цель в тумане не даёт имя, HP и полоску")
  pose(mark.position+Vector3(0.,0.,1.4))
  expected="Ратник без герба"
 elif kind.begins_with("mine"):
  if not ok(w.enemies.size()==1,"реальный враг этажа "+kind):quit(93);return
  mark=w.enemies[0]
  pose(Vector3(-5.5315,0.,-2.1063) if kind=="mine3" else mark.position+Vector3(0.,0.,1.8))
  expected={"mine1":"Сторож штольни","mine2":"Волк в глубине","mine3":"Штольневая крыса"}[kind]
 elif kind=="ooze":
  mark=w.ooze
  pose(mark.position+Vector3(2.85,0.,0.))
  expected="Слизь грота"
 else:quit(94);return
 mark.set_meta("timer",999.)
 await ticks(8)
 w.follow()
 if kind=="wolf":w.cam.size=12.
 await click_world(mark)
 if not ok(w.target==mark,("обычный ПКМ" if kind=="mine3" else "обычный ЛКМ")+" выбрал настоящего врага "+kind):quit(95);return
 print("ENEMY_HUD OBSERVED ",kind," TOP [",w.panel.status.text,"] BOTTOM [",w.hud.text,"] camera ",w.cam.global_transform)
 if current:
  ok(held(expected) and w.panel.status.text==w.hud.text,"единые верх и низ: "+expected)
  ok(check_width(w.panel.status.text),"имя и HP помещаются в верхней плашке")
  ok(not ("Волк0" in w.panel.status.text or "Волк1" in w.panel.status.text or "Волк2" in w.panel.status.text or "Страж1" in w.panel.status.text),"нет технических имён")
 elif kind in ["wolf","boss"]:
  ok(w.panel.status.text.begins_with("Страж"),"несоответствие воспроизведено в базе")
 else:
  ok(held(expected),"прежнее локальное имя этажа или грота")
 await snap(kind+"-target")
 if current:
  if kind=="boss":
   pose(Vector3(0.,0.,10.))
   w.target=mark
   await ticks(6)
   await update_hud()
   ok(w.panel.status.text.is_empty() and not ("Ратник" in w.hud.text) and not w.target_has_health(mark),"старое выделение за пределом видимости не показывает Ратника")
  elif kind=="wolf":
   var g:Node3D
   pose(Vector3(-111.,0.,-206.))
   await ticks(12)
   for o in w.enemies:
    if is_instance_valid(o) and str(o.name).begins_with("Гоблин"):
     g=o
     break
   if ok(is_instance_valid(g),"существующий гоблин подгрузился"):
    g.show()
    ok(w.target_display_name(g)=="Гоблин","гоблин не называется общим стражем")
 print("ENEMY_HUD_FAIL ",failed)
 quit(failed)
