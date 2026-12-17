extends SceneTree

var fails:=0
func _initialize():run.call_deferred()
func ok(c:bool,s:String)->void:
 print("BAG ", "OK " if c else "FAIL ",s)
 if not c:fails+=1
func wait_frames(n:int):
 for i in n:await process_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false)
 var img:=root.get_texture().get_image()
 ok(img.get_size()==Vector2i(1280,720) and img.save_jpg(OS.get_environment("BAG_OUT").path_join(name+".jpg"),.9)==OK,"native frame 1280×720 "+name)
func key(code:int):
 for down in [true,false]:
  var event:=InputEventKey.new()
  event.pressed=down
  event.keycode=code
  event.physical_keycode=code
  root.push_input(event,true)
func enter(fresh:bool):
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 if fresh:
  m.create()
  m.entry.text="Следопыт"
  m.prepare_clothes()
  m.starter_page()
  m.apply_recommendations()
 m.enter(fresh)
 await scene_changed
 await wait_frames(14)
 return current_scene
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var w=await enter(true)
 key(KEY_I)
 await wait_frames(16)
 ok(w.panel.mode=="I","actual inventory hotkey")
 if "--baseline" in OS.get_cmdline_user_args():
  await snap("01-before")
  quit(fails)
  return
 var scroll:ScrollContainer=w.panel.window.find_child("BagScroll",true,false)
 ok(scroll!=null and w.inventory_capacity()==120 and scroll.get_node("BagCells").get_child_count()==120,"6 x 20 slots in base inventory")
 ok(scroll.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED and scroll.get_v_scroll_bar().visible,"vertical scrollbar; never horizontal")
 await snap("02-after")
 var bar:=scroll.get_v_scroll_bar()
 var wheel:=InputEventMouseButton.new()
 wheel.pressed=true
 wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
 wheel.position=scroll.get_global_transform_with_canvas()*Vector2(350,320)
 wheel.global_position=wheel.position
 root.push_input(wheel,true)
 await wait_frames(4)
 ok(scroll.scroll_vertical>0,"real wheel scrolls the grid")
 scroll.scroll_vertical=int(bar.max_value-bar.page)
 await wait_frames(5)
 ok(scroll.scroll_vertical>1200 and w.panel.bag_scroll_position==scroll.scroll_vertical,"last row reachable and position recorded")
 await snap("03-last-row")
 w.panel.choose_filter(3)
 await wait_frames(11)
 scroll=w.panel.window.find_child("BagScroll",true,false)
 ok(is_instance_valid(scroll) and scroll.scroll_vertical==0 and scroll.get_node("BagCells").get_child_count()==120,"filter returns to first row, not a smaller bag")
 w.panel.close()
 ok(w.panel.quick.size()==9 and w.panel.quick[0]=="health","nine quickslots intact")
 var baseline:Dictionary=w.bag.duplicate()
 var original_hp:float=w.hp
 var base_bottles:int=w.bottles
 w.hp=original_hp-12.
 w.panel.consume(0)
 ok(w.bottles==base_bottles-1 and w.hp>original_hp-12.,"quick use still consumes original potion")
 var inspect_capacity=w.bag_capacity
 ok(not inspect_capacity.counts({"ore":0,"wood":5,"_order":["wood"],"_tome_note":1},1,{},"").has("_tome_note"),"zero and metadata excluded")
 w.bag={"wood":5,"sword":1,"test_pack":1,"test_large_pack":1,"test_space_ring":1,"_quick":w.panel.quick}
 w.bottles=0
 var items_before:int=w.carried_stacks().size()
 for i in 120-items_before:
  w.bag["old_item_%03d"%i]=1
 ok(w.carried_stacks().size()==120 and not w.can_receive_items({"herb":1}) and w.can_receive_items({"wood":1}),"filled one ID per stack: new stack blocked but existing allowed")
 ok(w.can_receive_items({"wood":-5,"herb":1}),"an atomic exchange may reuse its freed cell")
 w.bag.erase("old_item_000")
 w.bag["fiber"]=2
 var first_recipe:String=w.Wardrobe.IDS[0]
 ok(w.has_craft_materials(first_recipe) and not w.can_craft(first_recipe) and not w.craft_item(first_recipe) and w.bag.fiber==2,"full bag denies craft without consuming materials")
 w.bag.fiber=1
 ok(w.can_craft(first_recipe),"craft may use the cell freed by its last ingredient")
 w.bag.erase("fiber")
 w.bag["old_item_000"]=1
 var resource:=Node3D.new()
 w.add_child(resource)
 resource.position=w.hero.position
 resource.set_meta("resource_id","herb")
 w.loot.push_front(resource)
 ok(w.collect() and resource in w.loot and not w.bag.has("herb"),"full bag leaves real collection object untouched")
 w.loot.erase(resource)
 resource.queue_free()

 w.bag_capacity.providers={
  "test_pack":{"slot":"back","extra_rows":4},
  "test_large_pack":{"slot":"back","extra_rows":8},
  "test_space_ring":{"slot":"ring_space","extra_rows":12}
 }
 ok(w.equip_capacity_item("test_pack") and w.inventory_capacity()==144,"test backpack opens four real rows")
 ok(w.equip_capacity_item("test_large_pack") and w.inventory_capacity()==168,"test upgrade replaces rather than stacks with regular backpack")
 ok(w.equip_capacity_item("test_space_ring") and w.inventory_capacity()==240,"compatible separate test ring opens rows")
 for i in 50:w.bag["new_item_%03d"%i]=1
 var before_count:int=w.carried_stacks().size()
 var bag_before:Dictionary=w.bag.duplicate(true)
 ok(not w.equip_capacity_item("test_space_ring") and w.inventory_capacity()==240 and w.carried_stacks().size()==before_count and w.bag==bag_before,"over-capacity removal rejected atomically; nothing disappears")
 for i in 50:w.bag.erase("new_item_%03d"%i)
 ok(w.equip_capacity_item("test_space_ring") and w.inventory_capacity()==168,"safe removal when under limit")
 w.equipment.erase("back")
 w.bag=baseline
 w.bottles=base_bottles
 w.bag["bone"]=4
 w.bag["_tome_qatest"]=1
 ok(w.save_session(),"native save through original session")
 w=await enter(false)
 key(KEY_I)
 await wait_frames(10)
 ok(w.inventory_capacity()==120 and w.carried_stacks().get("bone",0)==4 and w.bag.get("_tome_qatest",0)==1,"old dictionary shape, quantities and metadata survive Continue")
 w.panel.close()
 await wait_frames(4)
 print("BAG_CAPACITY_FAIL ",fails)
 quit(fails)
