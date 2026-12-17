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
func move_to(p:Vector2):
 var move=InputEventMouseMotion.new()
 move.position=p
 move.global_position=p
 root.push_input(move)
func click(p:Vector2):
 move_to(p)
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
 var points:int=world.skill_points
 var panel=world.panel
 press_tab()
 await process_frame
 expect(panel.mode=="Tab","Tab opens full tree")
 var board:Control=panel.skill_board
 var item:=-1
 for id:int in Branches.NODE:
  if world.can_learn(id) and Branches.NODE[id][1].is_empty():
   item=id
   break
 expect(item>=0,"one root is purchasable; learned=%s"%[world.learned])
 if item<0:quit(1);return
 await screenshot("01-available")
 if board.has_method("_draw_hover"):
  move_to(point(board,board.pos(item)))
  await screenshot("01a-hover")
  expect(board.hovered==item and not board.hover_name.is_empty(),"root hover has name")
  expect(panel.selected==-1 and not is_instance_valid(panel.skill_card),"hover leaves card closed")
 click(point(board,board.pos(item)))
 await process_frame
 expect(panel.selected==item and world.skill_points==points,"LMB selects node, does not spend")
 if board.has_method("_draw_hover"):await screenshot("01b-selected")
 var button:=button_for(panel.skill_card,"За очко")
 expect(button!=null and not button.disabled,"real card action")
 if button==null:quit(1);return
 click(point(button,button.size*.5))
 await process_frame
 expect(world.learned_skill(item) and world.skill_points==points-1,"real purchase spends one point")
 if board.has_method("glow_new_skill"):
  expect(board.pulse_tween!=null and board.pulse_tween.is_running(),"visual pulse starts")
  expect(not board.pulse_layer.is_processing(),"no permanent process loop")
 var cfg:=ConfigFile.new()
 expect(cfg.load("user://test-ui.cfg")==OK and item in cfg.get_value("session","progress",[])[8],"learned node persisted")
 await screenshot("02-wave-begin")
 await screenshot("03-wave-travel")
 for i in 14:await process_frame
 await screenshot("04-wave-arrival")
 for i in 38:await process_frame
 if board.has_method("glow_new_skill"):
  expect(not board.pulse_tween.is_running() and board.pulse_edges.is_empty(),"pulse stops and clears")
 await screenshot("05-active")
 var overview:=button_for(panel.window,"Обзор")
 click(point(overview,overview.size*.5))
 await process_frame
 expect(is_equal_approx(board.zoom,board.FAR),"original overview button")
 await screenshot("06-overview")
 var hybrid:=57
 board.focus_node(hybrid,false)
 await process_frame
 click(point(board,board.pos(hybrid)))
 await process_frame
 var jump:=button_for(panel.skill_card,"К узлу")
 expect(jump!=null,"existing hybrid prerequisite jump")
 if jump!=null:
  click(point(jump,jump.size*.5))
  await process_frame
  expect(board.focused_requirement==Branches.HYBRIDS[hybrid].anchors[0],"jump reaches required node")
 print("TREE_GLOW_FAIL ",failures)
 quit(failures)
