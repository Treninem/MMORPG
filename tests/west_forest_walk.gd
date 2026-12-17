extends SceneTree
var fails:=0
func _initialize():run.call_deferred()
func expect(b:bool,text:String):
 print("WEST ",("OK " if b else "FAIL "),text)
 if not b:fails+=1
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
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
 var route=[Vector2(24,-149),Vector2(-4,-151),Vector2(-25,-154),Vector2(-40,-157)]
 var p:Vector2=route[0]
 w.hero.position=Vector3(p.x,w.terrain.ground_y(p.x,p.y),p.y)
 w.terrain.update(w.hero.position)
 for i in 12:await physics_frame
 var floors=w.find_children("WForestFloor","Node3D",true,false)
 expect(floors.size()==2,"подгружены оба сегмента подлеска")
 var grass_count:=0
 for yard in floors:grass_count+=int(yard.get_meta("forest_grass_count",0))
 expect(grass_count>500 and grass_count<16000,"количество травяных пучков %d"%grass_count)
 var infringements:=0
 var roads:Array=[]
 for row in w.terrain.roads:
  var points:PackedVector2Array=row[1]
  for i in range(1,points.size()):
   if points[i].x>=-60 and points[i].x<32 and points[i].y>=-183 and points[i].y<-126:
    roads.append([points[i-1],points[i],float(row[0])*.5+.18])
 for yard in floors:
  for field in yard.find_children("ТравянойЯрус_*","MultiMeshInstance3D",true,false):
   var mm:MultiMesh=field.multimesh
   for i in mm.instance_count:
    var origin:Vector3=field.to_global(mm.get_instance_transform(i).origin)
    var pt:=Vector2(origin.x,origin.z)
    for row in roads:
     var rect:=Rect2(row[0].min(row[1]),row[0].max(row[1])-row[0].min(row[1])).grow(row[2]+2.)
     if rect.has_point(pt) and pt.distance_to(Geometry2D.get_closest_point_to_segment(pt,row[0],row[1]))<row[2]+.01:
      infringements+=1
      break
 expect(infringements==0,"полотно: %d пучков травы внутри дороги"%infringements)
 for target:Vector2 in route.slice(1)+[route[2],route[1],route[0]]:
  w.command_route(Vector3(target.x,w.terrain.ground_y(target.x,target.y),target.y))
  var ticks:=0
  while ticks<600 and Vector2(w.hero.position.x,w.hero.position.z).distance_to(target)>.70:
   await physics_frame
   ticks+=1
  expect(ticks<600,"герой дошёл %s, кадры физики %d"%[target,ticks])
 print("WEST_FAIL ",fails)
 quit(fails)
