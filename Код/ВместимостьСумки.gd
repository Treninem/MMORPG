extends RefCounted

const COLUMNS:=6
const BASE_ROWS:=20
const BASE_SLOTS:=COLUMNS*BASE_ROWS
const Backpack=preload("res://Код/ДорожныйРюкзак.gd")
# id -> {"slot":"back" or "accessory_*", "extra_rows": int}
var providers:Dictionary={Backpack.ID:{"slot":Backpack.SLOT,"extra_rows":Backpack.EXTRA_ROWS}}

func capacity(equipment:Dictionary)->int:
 var rows:=BASE_ROWS
 for slot in equipment:
  var id=equipment[slot]
  var provider:Dictionary=providers.get(id,{})
  if provider.get("slot","")==slot:
   rows+=maxi(0,int(provider.get("extra_rows",0)))
 return rows*COLUMNS

func counts(bag:Dictionary,bottles:int,equipment:Dictionary,weapon:String)->Dictionary:
 var result:Dictionary={}
 for id in bag:
  if not id is String or id.begins_with("_") or id=="health":continue
  var amount=bag[id]
  if (amount is int or amount is float) and amount>0:result[id]=int(amount)
 if bottles>0:result["health"]=bottles
 var worn:=equipment.values()
 if not weapon.is_empty():worn.append(weapon)
 for id in worn:
  if result.has(id):
   result[id]-=1
   if result[id]<=0:result.erase(id)
 return result

func accepts(bag:Dictionary,bottles:int,equipment:Dictionary,weapon:String,deltas:Dictionary)->bool:
 var before:=counts(bag,bottles,equipment,weapon).size()
 var predicted:=bag.duplicate()
 var healing:=bottles
 for id in deltas:
  if id=="health":healing+=int(deltas[id])
  else:predicted[id]=int(predicted.get(id,0))+int(deltas[id])
 # Legacy overflowing saves remain readable. Combining a stack or freeing space is allowed.
 return counts(predicted,healing,equipment,weapon).size()<=maxi(capacity(equipment),before)

func can_change_worn(bag:Dictionary,bottles:int,equipment:Dictionary,weapon:String,next_equipment:Dictionary,next_weapon:String)->bool:
 var before:=counts(bag,bottles,equipment,weapon).size()
 var after:=counts(bag,bottles,next_equipment,next_weapon).size()
 var limit:=capacity(next_equipment)
 if limit<capacity(equipment):return after<=limit
 return after<=maxi(limit,before)
