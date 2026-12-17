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
 156:[115,8,"sword_damage",1.,"Верная кромка · 03"],
 72:[49,5,"self_ward",4.,"Личный заслон"],
 104:[72,7,"self_heal",1.,"Самопомощь · 01"],
 136:[97,8,"bow_still_damage",1.,"Тихий выстрел I"],
 140:[100,9,"bow_reach",.2,"Линия прицела · 04"],
 234:[138,10,"bow_crit",.005,"Ястребиный глаз · 04"],
 235:[183,10,"bow_still_damage",1.,"Тихий выстрел II"],
 138:[99,8,"bow_reach",.2,"Линия прицела · 03"],
 139:[99,8,"bow_damage",1.,"Тяжёлая стрела · 01"],
 183:[100,9,"bow_crit",.005,"Ястребиный глаз · 03"],
 65:[47,4,"bow_crit",.005,"Ястребиный глаз · 01"],
 67:[47,4,"bow_slow",.01,"Стрела в шаг · 01"],
 97:[65,6,"bow_reach",.2,"Линия прицела · 01"],
 99:[67,6,"bow_reach",.2,"Линия прицела · 02"],
 100:[67,7,"bow_armor_cut",1.,"Пробивной наконечник · 01"],
 76:[52,4,"spear_far_crit",.005,"Держать дистанцию · 01"],
 77:[4,4,"spear_damage",1.,"Верное острие · 01"],
 108:[76,6,"spear_outer_armor",1.,"Кончик копья · 01"],
 148:[108,8,"spear_far_crit",.005,"Держать дистанцию · 02"]
}
const CAPS={
 "spell_range":1.5,"spell_saving":.15,"mana_reserve":30.,
 "armor":12.,"guard_time":1.5,"guard_cooldown":2.,"sword_crit":.08,"sword_damage":10.,
 "self_ward":4.,"self_heal":8.,"bow_damage":10.,
 "bow_still_damage":6.,
 "bow_crit":.08,"bow_slow":.09,"bow_reach":2.,"bow_armor_cut":10.,
 "spear_far_crit":.08,"spear_damage":10.,"spear_outer_armor":10.
}
const DESCRIPTION={
 "spell_range":"+0,15 м к дальности направленного заклинания. Не меняет ближний бой.",
 "spell_saving":"−1% к расходу маны на заклинания. Общий предел 15%; платное умение стоит не меньше 1 маны.",
 "mana_reserve":"+3 к максимальной мане.",
 "armor":"+1 к броне постоянно.",
 "guard_time":"+0,15 с к длительности Защитной стойки.",
 "guard_cooldown":"−0,2 с к откату Защитной стойки. Откат не меньше 4 с.",
 "sword_crit":"+0,5 п.п. к шансу критического попадания мечом.",
 "sword_damage":"+1 к физическому урону обычного удара мечом.",
 "self_ward":"После самолечения Восстановлением: барьер 4 HP на 3 с. Откат 8 с. Не складывается.",
 "self_heal":"+1 HP к самолечению умением Восстановление; не влияет на зелья и травы.",
 "bow_still_damage":"1 с покоя: +1 к 1-й стреле.\nШаг сбрасывает готовность.\nОткат 5 с даже при промахе.",
 "bow_damage":"+1 к физическому урону попавшей стрелы.",
 "bow_crit":"+0,5 п.п. к шансу критического попадания стрелой.",
 "bow_slow":"+1 п.п. к замедлению движущейся обычной цели на 1,5 с. Откат 6 с, на босса не действует.",
 "bow_reach":"+0,2 м к дальности лука.",
 "bow_armor_cut":"+1 к пробитию брони при выстреле с 8 м. Не опускает броню ниже нуля.",
 "spear_far_crit":"+0,5 п.п. к шансу критического попадания копьём с расстояния больше 3 м.",
 "spear_damage":"+1 к физическому урону прямого попадания копьём.",
 "spear_outer_armor":"+1 к пробитию брони во внешней трети дальности копья. Не опускает броню ниже нуля."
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
