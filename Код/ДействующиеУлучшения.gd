extends RefCounted

# IDs are old graph nodes, not new coordinates. Mechanics retain the draft promise.
# [direct prerequisite, minimum hero level, effect key, amount, card title]
const NODE={
 15:[13,4,"spell_range",.15,"Дальний знак · 01"],
 58:[43,4,"spell_saving",.01,"Экономия чар · 01"],
 87:[58,5,"mana_reserve",3.,"Резерв арканиста · 01"],
 123:[87,7,"spell_range",.15,"Дальний знак · 02"],
 212:[123,9,"spell_saving",.01,"Экономия чар · 02"],
 23:[20,4,"armor",1.,"Слои стали · 01"],
 63:[3,4,"armor",1.,"Слои стали · 02"],
 93:[63,5,"guard_time",.15,"Долгая стойка · 02"],
 94:[63,6,"armor",1.,"Слои стали · 03"],
 95:[23,6,"guard_cooldown",.2,"Быстрое прикрытие · 01"],
 80:[54,4,"sword_crit",.005,"Точная рука · 01"],
 114:[80,5,"sword_damage",1.,"Верная кромка · 01"],
 115:[114,6,"sword_damage",1.,"Верная кромка · 02"],
 155:[114,7,"sword_crit",.005,"Точная рука · 02"],
 156:[115,8,"sword_damage",1.,"Верная кромка · 03"]
}
const CAPS={
 "spell_range":1.5,"spell_saving":.15,"mana_reserve":30.,
 "armor":12.,"guard_time":1.5,"guard_cooldown":2.,"sword_crit":.08,"sword_damage":10.
}
const DESCRIPTION={
 "spell_range":"+0,15 м к дальности направленного заклинания. Не меняет ближний бой.",
 "spell_saving":"−1% к расходу маны на заклинания. Общий предел 15%; платное умение стоит не меньше 1 маны.",
 "mana_reserve":"+3 к максимальной мане.",
 "armor":"+1 к броне постоянно.",
 "guard_time":"+0,15 с к длительности Защитной стойки.",
 "guard_cooldown":"−0,2 с к откату Защитной стойки. Откат не меньше 4 с.",
 "sword_crit":"+0,5 п.п. к шансу критического попадания мечом.",
 "sword_damage":"+1 к физическому урону обычного удара мечом."
}

static func totals(learned:Array)->Dictionary:
 var result={}
 var processed={}
 for id in learned:
  if not NODE.has(id) or processed.has(id):continue
  processed[id]=true
  var key:String=NODE[id][2]
  result[key]=minf(CAPS[key],result.get(key,0.)+NODE[id][3])
 return result
