extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("NPC ", "OK " if found else "FAIL ",n)
 if not found:fails+=1
func shot(label:String):
 if DisplayServer.get_name()=="headless":return
 for i in 10:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("MMO_SHOTS").path_join(label+".png"))
func check_outfit(unit:Node3D,sex:String,dye:int,wants_hair:bool,bracers:bool):
 expect(unit.scene_file_path.get_file()==sex+".gltf",sex+" использует родную сцену")
 expect(unit.get_meta("villager_appearance",false),"облик применён "+sex)
 var rig:Skeleton3D=unit.find_children("*","Skeleton3D",true,false)[0]
 var parts=rig.get_children().filter(func(n):return n.has_meta("wardrobe_piece"))
 expect(parts.size()==(5 if bracers else 4),"видимая одежда на скелете "+sex)
 expect(parts.any(func(n):return n.get_meta("starter_dye",-1)==dye),"действительный цвет одежды "+sex)
 expect((rig.get_node_or_null("ГардеробВолос")!=null)==wants_hair,"без повторного дефолтного парика "+sex)
 expect(unit.find_children("*","AnimationPlayer",true,false).size()==1,"сохранился родной AnimationPlayer "+sex)

func portrait(w:Node3D,unit:Node3D,label:String):
 if DisplayServer.get_name()=="headless":return
 var camera=Camera3D.new()
 w.add_child(camera)
 camera.environment=w.cam.environment
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.6
 camera.far=45.
 var front=unit.global_transform.basis.z.normalized()
 var side=unit.global_transform.basis.x.normalized()
 camera.global_position=unit.global_position+front*4.8+side*.65+Vector3.UP*1.35
 camera.look_at(unit.global_position+Vector3.UP*.96)
 camera.current=true
 await shot(label)
 w.cam.current=true
 camera.queue_free()

func run():
 if "--test-ui" not in OS.get_cmdline_user_args():
  push_error("Use -- --test-ui; a test save is required.")
  quit(2)
  return
 DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-ui.cfg"))
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт"
 m.prepare_starter()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 var w=current_scene
 w.hero.position=Vector3(40,0,-180)
 w.hero.position.y=w.terrain.ground_y(40,-180)
 w.terrain.update(w.hero.position)
 await physics_frame
 var v=w.villagers
 expect(v.actors.has("N01") and v.actors.has("N03"),"оба жителя в исходном чанке")
 if v.actors.size()!=2:quit(1);return
 var a=v.actors["N01"].unit
 var b=v.actors["N03"].unit
 var ac=a.position
 var bc=b.position
 check_outfit(a,"Female",8,true,false)
 check_outfit(b,"Male",9,false,true)
 var extra=w.terrain.active[Vector2i(0,-2)].find_child("NPC3",true,false)
 expect(extra.scene_file_path.get_file()=="Male.gltf" and not extra.has_meta("villager_appearance"),"NPC3 не изменён")
 var da=v.actors["N01"]
 var db=v.actors["N03"]
 for actor in [da,db]:
  for i in range(1,actor.path.size()):
   expect(w.clear_segment(actor.path[i-1],actor.path[i]),"сегмент "+str(actor.def.id)+" "+str(i))
 print("NPC DEBUG ",da.path," ",db.path)
 expect(v.phase()==0 and da.index==0 and db.index==0,"дневные точки работы")
 v.minutes=1020.
 for i in 12:v.update(.1)
 expect(a.position.distance_to(ac)>.2 and b.position.distance_to(bc)>.2,"вечером двигаются оба")
 w.hero.position=a.position+Vector3(0.,0.,.7)
 expect(w.conversation_prompt()=="E · Поговорить: Дара","видна подсказка взаимодействия с Дарой")
 w.panel.keys[4]=KEY_F
 expect(w.conversation_prompt()=="F · Поговорить: Дара","подсказка учитывает назначенную клавишу")
 var saved_portal=w.portal
 w.portal=w.hero.position
 expect(w.conversation_prompt().is_empty(),"переход важнее подсказки NPC")
 w.portal=saved_portal
 var blocking=Node3D.new()
 w.add_child(blocking)
 blocking.position=w.hero.position
 w.loot.append(blocking)
 expect(w.conversation_prompt().is_empty(),"предмет важнее подсказки NPC")
 w.loot.erase(blocking)
 w.enemies.append(blocking)
 expect(w.conversation_prompt().is_empty(),"близкий враг важнее подсказки NPC")
 w.enemies.erase(blocking)
 blocking.queue_free()
 w.panel.command(KEY_F)
 w.panel.keys[4]=KEY_E
 print("NPC DEBUG talk ",a.position," ",w.hero.position," ",w.clear_segment(Vector2(a.position.x,a.position.z),Vector2(w.hero.position.x,w.hero.position.z)))
 expect(w.panel.mode=="npc" and v.speaking=="N01","новый разговор через E")
 w.follow()
 await portrait(w,a,"57 — Дара у трактира")
 ac=a.position
 bc=b.position
 for i in 14:v.update(.1)
 expect(a.position==ac and b.position.distance_to(bc)>.25,"в разговоре замирает только собеседник")
 w.panel.command(KEY_ESCAPE)
 for i in 180:v.update(.1)
 print("NPC DEBUG even ",a.position," ",b.position," ids ",da.index," ",db.index)
 expect(a.position.distance_to(ac)>.25 and da.index==da.def.stops[1] and db.index==db.def.stops[1],"после Esc оба доходят до вечерних точек")
 v.minutes=1320.
 for i in 180:v.update(.1)
 expect(da.index==da.def.stops[2] and db.index==db.def.stops[2],"оба пришли к ночным точкам")
 w.hero.position=b.position+Vector3(0.,0.,.7)
 w.panel.command(KEY_E)
 print("NPC DEBUG kest ",b.position," ",w.hero.position," ",w.panel.mode)
 expect(v.speaking=="N03" and w.panel.mode=="npc","у Кеста отдельный разговор")
 w.follow()
 await portrait(w,b,"58 — Кест у кузницы")
 w.panel.command(KEY_ESCAPE)
 v.minutes=419.99
 for i in 180:v.update(.1)
 expect(da.index==da.def.stops[0] and db.index==db.def.stops[0],"следующим утром оба возвращаются к работе")
 for result in [[419.99,2],[420.,0],[1019.99,0],[1020.,1],[1319.99,1],[1320.,2]]:
  v.minutes=result[0]
  expect(v.phase()==result[1],"граница времени "+str(result[0]))
 v.minutes=1100.
 for i in 180:v.update(.1)
 var previous:Vector3=da.unit.position
 w.hero.position=Vector3.ZERO
 w.terrain.update(Vector3.ZERO)
 await process_frame
 expect(v.actors.is_empty(),"жители уходят при выгрузке чанка")
 w.hero.position=Vector3(40,0,-180)
 w.terrain.update(w.hero.position)
 await process_frame
 expect(v.actors.size()==2 and v.actors["N01"].index==3 and v.actors["N03"].index==3,"без двойников; учтено текущее вечернее расписание после загрузки")
 check_outfit(v.actors["N01"].unit,"Female",8,true,false)
 check_outfit(v.actors["N03"].unit,"Male",9,false,true)
 expect(v.actors["N01"].unit.position==previous,"позиция сохраняется при повторной загрузке в той же фазе")
 expect(w.target==null and v.speaking.is_empty(),"разговор не выбирает боевую цель и не оставляет NPC на паузе")
 v.minutes=1110.
 w.save_session()
 var save=ConfigFile.new()
 save.load("user://test-ui.cfg")
 expect(is_equal_approx(float(save.get_value("session","villager_clock",0.)),1110.),"время записано в сохранение")
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 m=current_scene
 m.enter(false)
 await scene_changed
 w=current_scene
 expect(absf(w.villagers.minutes-1110.)<.1,"время загружено из сохранения")
 print("NPC_FAIL ",fails)
 quit(fails)
