extends RefCounted
const skills=[{"physical":18.},{"fire":38.},{"physical":7.}]
static func hit_chance(src:Dictionary,dst:Dictionary)->float:
 return clampf(.95+(src.get("accuracy",0)-dst.get("dodge",0))/200.,.1,.99)
static func strike(src,dst,damage,opt={},hit=-1.,crit=-1.):
 if opt.get("pvp",false) and (not opt.get("legal",false) or opt.get("safe",true)):return 0.
 var barrier=opt.get("barrier",{})
 if barrier.get("hp",0)>0:dst=barrier
 var chance=1. if opt.get("sure",false) else hit_chance(src,dst)
 if (randf() if hit<0 else hit)>=chance:return 0.
 var critical=(randf() if crit<0 else crit)<clampf(src.get("crit",.05)-dst.get("guard",0),0,.6)
 var total=0.
 var pure=0.
 for k in damage:
  var raw=maxf(0,damage[k]+src.get("weapon",{}).get(k,0)*opt.get("factor",1.)+src.get("power",0)*opt.get("weight",0.))*src.get("mastery",1.)*(src.get("mult",1.5) if critical else 1.)
  if k=="true":
   pure+=raw
   continue
  var r=dst.get(k,0.)
  r=clampf(r-maxf(0,r)*src.get("percent",0.)-src.get("pen",0.),-100.,400.)
  total+=raw*(50./(50.+r) if r>=0 else 1.-r/(50.-r))
 total*=1.-clampf(dst.get("reduction",0.),0.,1.)
 if total>0 and dst.get("shield",0)>0 and dst.get("angle",false) and dst.get("stamina",0)>=1:
  total*=1.-clampf(dst.shield-src.get("shield_pen",0.),0,.8)
  dst.stamina-=1
 total=(total+pure)*opt.get("mode",1.)
 var absorbed=minf(total,dst.get("absorb",0.))
 dst.absorb=dst.get("absorb",0.)-absorbed
 dst.hp=maxf(0,dst.hp-total+absorbed)
 return total-absorbed
static func drink(d,amount):
 if d.count<1 or d.get("cooldown",0)>0 or d.get("forbidden",false):return 0.
 var gain=minf(d.max_hp-d.hp,maxf(0,amount))
 if gain>0:
  d.hp+=gain
  d.count-=1
 return gain
