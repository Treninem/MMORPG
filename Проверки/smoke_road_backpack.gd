extends SceneTree
var failures:=0
var world:Node
const ITEM:="road_backpack"
func _initialize():run.call_deferred()
func check(c:bool,s:String)->void:
 print("PACK ", "OK " if c else "FAIL ",s)
 if not c:failures+=1
func frames(n:int):
 for i in n:await physics_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false)
 var image:=root.get_texture().get_image()
 check(image.get_size()==Vector2i(1280,720) and image.save_jpg(OS.get_environment("PACK_OUT").path_join(name+".jpg"),.9)==OK,"1280 x 720 "+name)
func key(code:int):
 for down in [true,false]:
  var event:=InputEventKey.new()
  event.keycode=code
  event.physical_keycode=code
  event.pressed=down
  root.push_input(event,true)
func button(title:String)->Button:
 for node in world.panel.window.find_children("*","Button",true,false):
  if node.text==title:return node
 return null
func click(target:Button):
 if target!=null and not target.disabled:target.pressed.emit()
func right_click(target:Button):
 if target==null:return
 var event:=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_RIGHT
 event.pressed=true
 target.gui_input.emit(event)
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
 else:
  m.start()
  check(m.screen=="continue","native Continue screen")
 m.enter(fresh)
 await scene_changed
 world=current_scene
 await frames(15)
func harvest_fiber()->bool:
 # Move only in QA to fixtures already on the world terrain; collect via actual E, not bag injection.
 for anchor in [Vector3(-160,0,-174),Vector3(-103,0,-175),Vector3(-140,0,-240),Vector3(0,0,-128),Vector3(0,0,0)]:
  world.hero.position=world.story.ground(anchor)+Vector3.UP*.04
  world.hero.velocity=Vector3.ZERO
  world.path.clear()
  world.chase=false
  await frames(8)
  for node in world.loot.duplicate():
   if not is_instance_valid(node) or not node.is_visible_in_tree() or node.get_meta("resource_id","")!="fiber":continue
   world.hero.position=world.story.ground(node.position)+Vector3.UP*.04
   world.path.clear()
   await frames(3)
   key(KEY_E)
   if world.bag.get("fiber",0)>=3:return true
 return false
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 await enter(true)
 key(KEY_I)
 await frames(12)
 if "--baseline" in OS.get_cmdline_user_args():
  await snap("01-before")
  quit(failures)
  return
 var icon_path:="res://Рюкзак/Argon735.res"
 var tex=load(icon_path)
 check(tex is Texture2D and tex.get_width()==256 and tex.get_height()==234,"approved 735 transparent texture is natively loaded")
 check(world.inventory_capacity()==120 and world.panel.window.find_child("BackpackSlot",true,false).disabled,"starts at 120 and unoccupied back slot")
 click(button("Создание"))
 await frames(5)
 click(button("Рюкзаки"))
 await frames(5)
 check(is_instance_valid(button("Создать")) and button("Создать").disabled,"recipe visible without a book; missing real fiber prevents crafting")
 world.panel.close()
 check(await harvest_fiber(),"actual native fiber nodes yield three via E")
 var before:int=world.bag.get("fiber",0)
 key(KEY_I)
 await frames(5)
 click(button("Создание"))
 await frames(5)
 click(button("Рюкзаки"))
 await frames(5)
 await snap("02-crafted-recipe")
 click(button("Создать"))
 await frames(5)
 check(world.bag.get(ITEM,0)==1 and world.bag.get("fiber",0)==before-3 and world.inventory_capacity()==120,"craft consumes three fiber; bonuses only when worn")
 click(button("В инвентарь"))
 await frames(5)
 var cell:Button
 for el in world.panel.window.find_children("*","Button",true,false):
  if el.tooltip_text=="Дорожный рюкзак":cell=el
 check(cell!=null,"real item appears in six-column bag")
 right_click(cell)
 await frames(9)
 var slot:Button=world.panel.window.find_child("BackpackSlot",true,false)
 var scroll:ScrollContainer=world.panel.window.find_child("BagScroll",true,false)
 check(world.inventory_capacity()==144 and scroll.get_node("BagCells").get_child_count()==144 and not slot.disabled,"right-click equip actually exposes 24 more cells and gives equipped icon")
 var prior_quick:Array=world.panel.quick.duplicate()
 var weapon:String=world.weapon_id
 await snap("03-worn-144")
 await enter(false)
 key(KEY_I)
 await frames(10)
 check(world.equipment.get("back","")==ITEM and world.inventory_capacity()==144 and world.weapon_id==weapon and world.panel.quick==prior_quick,"Continue preserves backpack, capacity, weapon and quickslots")
 slot=world.panel.window.find_child("BackpackSlot",true,false)
 for i in 121-world.carried_stacks().size():world.bag["backpack_qa_%d"%i]=1
 var original:Dictionary=world.bag.duplicate(true)
 right_click(slot)
 await frames(5)
 check(world.equipment.get("back","")==ITEM and world.inventory_capacity()==144 and world.bag==original,"overfull right-click refuses removal without losing any stack")
 await snap("04-remove-denied")
 for id in world.bag.keys():
  if str(id).begins_with("backpack_qa_"):world.bag.erase(id)
 right_click(slot)
 await frames(5)
 check(not world.equipment.has("back") and world.bag.get(ITEM,0)==1 and world.inventory_capacity()==120,"safe removal returns backpack to bag and 120 slots")
 check(world.craft_cost("bow")=={"wood":2,"fiber":1} and world.craft_cost(world.story.STARTER_RECIPE)=={"fiber":1},"old weapon and story recipes unchanged")
 print("ROAD_BACKPACK_FAIL ",failures)
 quit(failures)
