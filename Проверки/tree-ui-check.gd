extends SceneTree
const Branches=preload("res://Код/Ветви.gd")
var failures:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("TREE_FOCUS ", "OK " if found else "FAIL ",n)
 if not found:failures+=1
func press_tab():
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=KEY_TAB
 e.physical_keycode=KEY_TAB
 root.push_input(e,true)
func click(p:Vector2):
 var move=InputEventMouseMotion.new()
 move.position=p
 move.global_position=p
 root.push_input(move)
 for state in [true,false]:
  var e=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.pressed=state
  e.position=p
  e.global_position=p
  e.button_mask=MOUSE_BUTTON_MASK_LEFT if state else 0
  root.push_input(e)
func point(node:Control,local:Vector2)->Vector2:
 return (node.get_global_transform_with_canvas()*local)*Vector2(root.size)/Vector2(1920.,1080.)
func button_for(card:Control,title:String,index:int=0)->Button:
 var candidates=card.get_children().filter(func(node):return node is Button and node.text==title)
 return candidates[index] if index<candidates.size() else null
func screenshot(name:String):
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 expect(img!=null and img.get_width()>=1280,"graphic viewport")
 if img!=null:img.save_png(OS.get_environment("TREE_FOCUS_SCREEN").get_base_dir().path_join(name+".png"))
func run():
 if "--test-ui" not in OS.get_cmdline_user_args() or OS.get_environment("TREE_FOCUS_SCREEN").is_empty():quit(2);return
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт"
 m.prepare_starter()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 for i in 10:await process_frame
 var world=current_scene
 var panel=world.panel
 var points:int=world.skill_points
 var bag:Dictionary=world.bag.duplicate()
 var known:Array=world.learned.duplicate()
 press_tab()
 await process_frame
 expect(panel.mode=="Tab","Tab opens full tree from playable world")
 if panel.mode!="Tab":quit(1);return
 var names:Array=panel.window.find_children("*","Label",true,false).map(func(l):return l.text)
 expect(names.has("ОБОЗНАЧЕНИЯ") and names.has("Пассивный навык") and names.has("Активное умение") and names.has("Стык направлений") and not str(names).contains("Конец ветки"),"compact three-item legend")
 var headings=panel.window.find_children("*","Label",true,false).filter(func(l):return l.text in ["ДРЕВО НАВЫКОВ","ОБОЗНАЧЕНИЯ"])
 expect(headings.size()==2 and headings.all(func(l):return l.get_theme_font("font").resource_path.contains("AshValleySerif")),"chosen headings font")
 var metal_count=panel.window.find_children("*","Panel",true,false).filter(func(n):return n.get_theme_stylebox("panel") is StyleBoxTexture).size()
 expect(metal_count>=2,"metal theme on tree banner and legend")
 var board:Control=panel.skill_board
 var runes=preload("res://Код/Руны.gd")
 var bindings=JSON.parse_string(FileAccess.get_file_as_string("res://Ресурсы игры/Интерфейс/Медальоны/Атлас_Привязки.json")).ids
 var covered:=0
 var live:=0
 var missing:Array=[]
 var primary:Dictionary={}
 for id:int in Branches.NODE:
  if Branches.is_live(id):live+=1
  if runes.atlas_icon(id)!=null and bindings.has(str(id)):
   covered+=1
   primary[bindings[str(id)].primary]=true
  else:missing.append(id)
 print("TREE_ATLAS coverage=",covered," live=",live," project=",Branches.NODE.size()-live," distinct_primary=",primary.size()," missing=",missing)
 var count_in_bounds:=0
 var clear_of_hud:=0
 board.overview()
 for id:int in Branches.NODE:
  if Rect2(Vector2.ZERO,board.size).has_point(board.pos(id)):count_in_bounds+=1
  if board.pos(id).y-board.radius(id)>=135 and board.pos(id).y+board.radius(id)<=922:clear_of_hud+=1
 expect(count_in_bounds==Branches.NODE.size(),"all nodes inside whole overview")
 expect(clear_of_hud==Branches.NODE.size(),"all nodes outside fixed title and HUD rows")
 await screenshot("01-overview")
 board.reset()
 await process_frame
 var item:=57
 var anchor:int=Branches.HYBRIDS[item].anchors[0]
 var initial_pos:Vector2=board.pos(item)
 click(point(board,initial_pos))
 await process_frame
 expect(panel.selected==item and is_instance_valid(panel.skill_card),"physical LMB opens live hybrid card")
 if panel.selected!=item:quit(1);return
 var card:Control=panel.skill_card
 var forward:Button=button_for(card,"К узлу")
 expect(forward!=null and not forward.disabled,"first prerequisite has visible jump button")
 if forward==null:quit(1);return
 click(point(forward,forward.size*.5))
 await process_frame
 expect(board.focused_requirement==anchor and board.pos(anchor).is_equal_approx(Vector2(790.,520.)),"first prerequisite centered clear of overlay")
 expect(panel.selected==item and panel.skill_card==card,"keeps hybrid card open")
 await screenshot("02-near")
 var back:Button=button_for(card,"К стыку")
 click(point(back,back.size*.5))
 await process_frame
 expect(board.focused_requirement==-1 and board.pos(item).is_equal_approx(Vector2(790.,520.)),"return clears marker and recenters same hybrid")
 var planned:=-1
 for id:int in Branches.HYBRIDS:
  if Branches.HYBRIDS[id].get("requires",[]).size()>0 and not Branches.is_live(id):
   planned=id
   break
 expect(planned>=0,"planned hybrid with another hybrid requirement")
 board.focus_node(planned,false)
 await process_frame
 click(point(board,board.pos(planned)))
 await process_frame
 expect(panel.selected==planned,"remote planned hybrid selectable")
 var data:Dictionary=Branches.HYBRIDS[planned]
 var link:Button=button_for(panel.skill_card,"К узлу",data.sectors.size())
 expect(link!=null,"required hybrid also has jump button")
 if link!=null:
  click(point(link,link.size*.5))
  await process_frame
  expect(board.focused_requirement==data.requires[0],"follows hybrid prerequisite")
  var overview:Button=button_for(panel.window,"Обзор")
  expect(overview!=null,"real overview button")
  click(point(overview,overview.size*.5))
  await process_frame
  expect(board.focused_requirement==-1 and panel.selected==-1,"overview clears requirement marker and selection")
 expect(world.skill_points==points and world.bag==bag and world.learned==known,"point, book and save data unchanged")
 board.focus_node(1005,false)
 await process_frame
 click(point(board,board.pos(1005)))
 await process_frame
 expect(panel.selected==1005 and is_instance_valid(panel.skill_card),"physical LMB opens distant project node")
 await screenshot("03-distant")
 expect(covered==1000 and live==54,"1000 loaded atlas tiles, including 54 live")
 print("TREE_FOCUS_FAIL ",failures)
 quit(failures)
