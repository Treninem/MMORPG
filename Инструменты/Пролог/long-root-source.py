from pathlib import Path
import math,sys,random,bpy
from mathutils import Vector
from mathutils.noise import noise_vector
p=Path(sys.argv[sys.argv.index('--')+1]);random.seed(713)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def mat(n,c):
 m=bpy.data.materials.new(n);m.diffuse_color=(*c,1);m.use_nodes=True
 b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=.92
 return m
stone=mat('Greybox | continuous wood',(.46,.46,.46));leaves=mat('Greybox | crown mass',(.29,.29,.29))
def xyz(v):return Vector((v[0],-v[1],v[2]))
def sweep(name,raw,n=13,ground=False):
 pts=[xyz(i[:3]) for i in raw]; rad=[i[3] for i in raw]; data=[]
 for i in range(len(pts)-1):
  a,b,c,d=pts[max(0,i-1)],pts[i],pts[i+1],pts[min(len(pts)-1,i+2)]
  for jj in range(5):
   t=jj/5;pt=.5*(2*b+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t);r=(1-t)*rad[i]+t*rad[i+1]
   data.append((pt,r))
 data.append((pts[-1],rad[-1]))
 vs=[];fs=[]
 for z,(pt,r) in enumerate(data):
  tangent=(data[min(z+1,len(data)-1)][0]-data[max(0,z-1)][0]).normalized()
  ref=Vector((0,0,1)) if abs(tangent.z)<.87 else Vector((1,0,0))
  u=tangent.cross(ref).normalized();v=tangent.cross(u).normalized()
  for j in range(n):
   a=j*2*math.pi/n;rr=r*(1+.07*math.sin(3*a+z*.13)+.04*math.cos(5*a-z*.19))
   q=rr*(math.cos(a)*u+math.sin(a)*v)
   if ground:
    # Broad structural buttress where it emerges, narrow ridge close to the earth.
    f=z/max(1,len(data)-1)
    q.z*=.86-.43*f if q.z>0 else .92
   vs.append(pt+q)
  if z:
   for j in range(n):fs.append(((z-1)*n+j,(z-1)*n+(j+1)%n,z*n+(j+1)%n,z*n+j))
 fs.extend([tuple(reversed(range(n))),tuple(range((len(data)-1)*n,len(data)*n))])
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],fs);mesh.update()
 o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);return o
curves=[
 [(0,0,-.27,.85),(0,0,.12,.76),(-.12,.06,.80,.62),(-.12,.10,1.56,.54),(.03,.16,2.38,.49),(.27,.20,3.17,.43),(.52,.28,4.14,.36),(.65,.39,5.08,.29),(.87,.41,6.04,.18),(1.05,.47,7.23,.035)],
 # roots: strongest runs diagonally away from the test path, then descends through ground.
 [(0,0,.49,.54),(.43,.29,.26,.42),(.76,.55,.13,.28),(1.06,.92,.075,.22),(1.45,1.17,.085,.185),(1.84,1.17,.105,.15),(2.21,1.30,.075,.12),(2.52,1.65,.037,.091),(2.86,1.86,-.11,.04)],
 [(-.06,.08,.34,.44),(-.27,.43,.20,.33),(-.53,.76,.10,.215),(-.76,.92,.055,.15),(-1.02,1.0,.017,.106),(-1.27,1.20,-.13,.037)],
 [(0,0,.31,.41),(.31,-.42,.19,.36),(.53,-.78,.07,.29),(.78,-1.12,-.015,.15),(.93,-1.47,-.15,.048)],
 [(-.12,.03,.27,.39),(-.57,-.15,.12,.32),(-.92,-.27,.04,.21),(-1.20,-.35,-.10,.10),(-1.39,-.45,-.18,.042)],
 [(.05,.13,2.80,.34),(-.45,.14,3.32,.34),(-1.15,.19,3.98,.28),(-1.83,.38,4.8,.22),(-2.39,.7,5.66,.14),(-3.03,1.13,6.11,.03)],
 [(.39,.21,3.52,.32),(.98,.10,3.96,.29),(1.63,-.25,4.48,.24),(2.30,-.69,5.05,.18),(2.92,-1.34,5.66,.12),(3.22,-1.84,6.26,.033)],
 [(.20,.15,3.03,.31),(.31,.77,3.78,.28),(.44,1.49,4.35,.20),(.58,2.25,5.05,.13),(.65,2.76,5.90,.035)],
 [(.4,.26,3.96,.26),(.27,-.32,4.48,.21),(.13,-1.02,5.00,.16),(-.34,-1.61,5.6,.096),(-.79,-2.14,6.29,.035)],
 [(-1.15,.19,3.98,.18),(-1.53,-.09,4.85,.16),(-1.94,-.41,5.48,.11),(-2.57,-.77,6.15,.032)],
 [(-1.77,.35,4.71,.15),(-2.15,1.04,5.17,.13),(-2.40,1.77,5.75,.09),(-2.59,2.06,6.39,.029)],
 [(1.56,-.22,4.43,.17),(1.95,-.22,5.0,.13),(2.14,-.02,5.7,.1),(2.36,.18,6.44,.032)],
 [(.57,2.17,4.96,.10),(.98,2.51,5.51,.092),(1.45,2.57,6.04,.05),(1.79,2.61,6.42,.026)],
 [(.83,.4,5.94,.13),(1.12,.83,6.44,.11),(1.48,1.30,7.04,.06),(1.65,1.60,7.54,.031)],
 [(0,0,.26,.23),(.23,.82,-.006,.135),(.37,1.12,-.097,.065),(.52,1.28,-.19,.030)],
 # Root split that adds human-scaled branching, not another trunk.
 [(1.43,1.15,.095,.135),(1.72,.88,.056,.091),(2.00,.80,.028,.064),(2.22,.85,-.125,.027)],
]
parts=[sweep('wood_part',r,ground=i in [1,2,3,4,14,15]) for i,r in enumerate(curves)]
def join(parts,n):
 bpy.ops.object.select_all(action='DESELECT')
 for o in parts:o.select_set(True)
 bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join()
 o=bpy.context.object;o.name=n;return o
wood=join(parts,'Long Root / continuous grey wood')
blend=wood.modifiers.new('Continuous junctions','REMESH');blend.mode='VOXEL';blend.voxel_size=.044;blend.use_smooth_shade=True
bpy.ops.object.modifier_apply(modifier=blend.name)
smooth=wood.modifiers.new('Soften root junctions','SMOOTH');smooth.factor=.65;smooth.iterations=4;bpy.ops.object.modifier_apply(modifier=smooth.name)
def dec(o,target):
 bpy.context.view_layer.objects.active=o
 o.data.calc_loop_triangles()
 d=o.modifiers.new('Budget topology','DECIMATE');d.ratio=min(1.,target/max(1,len(o.data.loop_triangles)));bpy.ops.object.modifier_apply(modifier=d.name)
 for f in o.data.polygons:f.use_smooth=True
 o.data.calc_loop_triangles()
dec(wood,5800);wood.data.materials.append(stone)
# One-sided layered end-growth; keep the two inner crown windows and branch silhouette open.
# Nine staggered primary plates, fourteen subordinate leaf masses and loose fringes; intentional holes.
# tuple: local x, local z, height, radii, twist, mesh subdivisions.
lobes=[
 (-3.15,.88,6.51,1.30,.64,.41,-.43,3),(-3.64,.58,6.80,.72,.56,.31,-.42,2),(-3.43,1.36,6.68,.74,.47,.29,.12,2),
 (-2.85,1.98,7.14,1.01,.70,.46,.39,3),(-2.39,2.38,7.00,.69,.45,.28,.59,2),(-3.21,2.14,6.89,.52,.52,.29,-.20,2),
 (-2.64,-.83,6.56,.94,.62,.40,.17,3),(-3.02,-1.47,6.47,.66,.42,.33,-.40,2),(-2.27,-1.15,6.84,.77,.48,.28,.24,2),
 (-1.22,-2.36,7.10,1.09,.73,.47,.40,3),(-1.77,-2.78,7.32,.56,.42,.33,.31,2),(-.55,-2.79,7.35,.67,.47,.32,-.38,2),
 (-.30,-1.32,7.75,.97,.58,.42,-.57,3),(.22,-1.82,7.79,.58,.42,.27,-.78,2),(-1.0,-1.29,7.69,.55,.44,.28,.34,2),
 (.91,.40,8.39,1.53,.81,.56,-.11,3),(1.85,.56,8.48,.88,.51,.36,.33,2),(.46,.20,8.62,.73,.52,.38,-.20,2),
 (1.66,1.50,7.88,1.03,.62,.44,.54,3),(2.20,1.83,8.01,.67,.42,.34,.34,2),(1.31,1.94,7.97,.64,.42,.30,.83,2),
 (.70,2.76,6.47,1.10,.64,.41,-.22,3),(.37,3.18,6.66,.61,.41,.29,-.48,2),(1.17,3.23,6.59,.66,.41,.29,.29,2),
 (1.91,2.72,6.82,1.01,.57,.37,.22,3),(2.43,2.57,6.94,.61,.45,.30,-.46,2),(1.75,3.11,7.20,.60,.44,.32,.50,2),
 (2.47,.06,6.92,1.10,.56,.40,.43,3),(3.04,.36,7.16,.71,.44,.33,.31,2),(2.53,-.42,6.97,.57,.45,.31,-.25,2),
 (3.45,-1.83,6.78,1.17,.77,.48,-.41,3),(4.03,-1.56,6.76,.66,.43,.29,-.82,2),(3.56,-2.47,7.03,.67,.46,.23,.14,2),
 (2.79,-.88,6.04,.84,.57,.35,-.34,2),(3.27,-.84,6.17,.63,.40,.30,.34,2),
 (-3.80,.98,7.05,.48,.36,.23,.09,2),(.91,3.58,6.61,.42,.33,.24,.25,2),(-.51,-3.18,7.11,.45,.30,.22,.33,2),
 (-1.88,.5,5.94,.76,.53,.42,-.22,2),(-1.60,.14,6.25,.80,.54,.42,-.35,2),
 (.32,-.80,6.37,.77,.53,.43,-.33,2),(.68,-1.00,6.67,.67,.46,.39,.33,2),
 (1.63,.93,6.93,.74,.49,.38,.42,2),(1.54,1.35,6.71,.56,.45,.32,.49,2),
]
twigpaths=[
 [(-1.50,.28,4.62,.12),(-1.73,.40,5.22,.082),(-1.86,.47,5.68,.041),(-2.01,.55,6.00,.021)],
 [(.18,-.34,4.52,.092),(.24,-.56,5.40,.074),(.31,-.76,6.02,.054),(.43,-.88,6.43,.017)],
 [(1.97,-.21,5.0,.085),(1.85,.19,5.69,.060),(1.74,.65,6.35,.037),(1.61,.97,6.94,.018)],
 [(2.82,-1.21,5.57,.087),(3.18,-1.09,5.95,.067),(3.37,-.76,6.25,.034),(3.56,-.44,6.55,.020)],
 [(.59,2.24,5.03,.095),(.36,2.63,5.55,.073),(.31,2.91,6.02,.039),(.38,3.17,6.61,.013)],
 [(.90,.60,6.44,.09),(1.21,.68,7.05,.058),(1.43,.60,7.69,.046),(1.72,.59,8.36,.018)],
]

from bpy_extras.mesh_utils import mesh_linked_triangles
import numpy as np
twigs=join([sweep('twig',line,n=7) for line in twigpaths],'distal tips')
dec(twigs,1200)
wood=join([wood,twigs],'Длинный корень | ствол, корни и ветви')
wood.data.materials.clear();wood.data.materials.append(stone)
for f in wood.data.polygons:f.material_index=0
bpy.ops.object.select_all(action='DESELECT');wood.select_set(True);bpy.context.view_layer.objects.active=wood
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(70),island_margin=.014)
bpy.ops.object.mode_set(mode='OBJECT')

def image_from(name,rgb,isdata=False):
    a=np.asarray(rgb,dtype=np.float32)
    if a.shape[-1]==3:a=np.concatenate([a,np.ones(a.shape[:2]+(1,),np.float32)],axis=-1)
    im=bpy.data.images.new(name,width=a.shape[1],height=a.shape[0],alpha=True)
    im.colorspace_settings.name='Non-Color' if isdata else 'sRGB'
    im.pixels.foreach_set(np.ascontiguousarray(a).ravel())
    im.file_format='PNG';im.filepath_raw=str(p/'assets'/(name+'.png'));im.save();return im
def texmat(m,im,normal=None):
    n=m.node_tree.nodes;lk=m.node_tree.links;out=n.get('Principled BSDF')
    tex=n.new('ShaderNodeTexImage');tex.image=im
    lk.new(tex.outputs['Color'],out.inputs['Base Color'])
    if normal:
        value=n.new('ShaderNodeTexImage');value.image=normal
        norm=n.new('ShaderNodeNormalMap');norm.inputs['Strength'].default_value=.60
        lk.new(value.outputs['Color'],norm.inputs['Color']);lk.new(norm.outputs['Normal'],out.inputs['Normal'])
    return tex,out
def bark_bake(o,n=1024):
    mesh=o.data;mesh.calc_loop_triangles();uv=mesh.uv_layers.active.data
    coords=np.zeros((n,n,3),np.float32);mask=np.zeros((n,n),bool)
    pos=np.array([v.co[:] for v in mesh.vertices],np.float32)
    for t in mesh.loop_triangles:
        verts=np.array([uv[x].uv[:] for x in t.loops],np.float32)*n
        x0,y0=np.maximum(0,np.floor(verts.min(0))).astype(int);x1,y1=np.minimum(n-1,np.ceil(verts.max(0))).astype(int)
        if x1<x0 or y1<y0:continue
        X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5)
        vv=verts-verts[0];det=vv[1,0]*vv[2,1]-vv[1,1]*vv[2,0]
        if abs(det)<.00001:continue
        dx=X-verts[0,0];dy=Y-verts[0,1]
        a=(dx*vv[2,1]-dy*vv[2,0])/det;b=(vv[1,0]*dy-vv[1,1]*dx)/det
        include=(a>=-.001)&(b>=-.001)&(a+b<=1.001)
        rr=np.array(t.vertices)
        W=(1-a-b)[...,None]*pos[rr[0]]+a[...,None]*pos[rr[1]]+b[...,None]*pos[rr[2]]
        coords[y0:y1+1,x0:x1+1][include]=W[include]
        mask[y0:y1+1,x0:x1+1]|=include
    q=coords[mask];x,y,z=q.T;r=np.hypot(x,y);phi=np.arctan2(y,x)
    wobble=.45*np.sin(1.9*z+3*phi)+.27*np.sin(4.3*z-6*phi)+.25*np.sin(4.5*r+2.7*z)
    fiss=np.exp(-((np.sin(16*phi+1.48*np.sin(4*phi)+.35*z+wobble+.10*np.sin(15*r)))/(.22+.054*np.sin(7*phi+1.23*z)))**2)
    fiss*=np.clip(.77+.21*np.sin(3.9*z+5*phi+.8*np.sin(13*phi))+.15*np.sin(5.2*z-4*phi),.26,1)
    secondary=np.exp(-((np.sin(27*phi-.55*z+.81*wobble))/ .17)**2)
    # On tall forks the grooves follow nearby branch axes, not a trunk-centred ring.
    # Soft blending where several longitudinal source lines meet keeps this the same continuous 3D field.
    idx=np.flatnonzero(z>2.47)
    H=q[idx];sumw=np.zeros(len(H),np.float32);sumf=np.zeros(len(H),np.float32)
    for branch in [curves[0],*curves[5:14],*twigpaths]:
        for seg,(A,B) in enumerate(zip(branch,branch[1:])):
            if max(A[2],B[2])<2.30:continue
            u=np.array([A[0],-A[1],A[2]],np.float32);v=np.array([B[0],-B[1],B[2]],np.float32);vector=v-u
            axis=vector/np.linalg.norm(vector);drel=H-u
            distance=np.einsum('ij,j->i',drel,axis);step=np.clip(distance,0,np.linalg.norm(vector))
            delta=drel-step[:,None]*axis
            distance2=np.einsum('ij,ij->i',delta,delta)
            rad=.5*(A[3]+B[3]);weight=np.exp(-distance2/(max(.08,rad*1.17)**2+.028))
            # Anisotropic coordinate along each local branch segment.
            lateral=H-(np.einsum('ij,j->i',H,axis))[:,None]*axis
            nh=np.einsum('ij,j->i',H,axis)
            ph=23.*lateral[:,0]+29.*lateral[:,1]+22.*lateral[:,2]+1.35*nh+.50*np.sin(6.8*nh+12*lateral[:,0])
            groove=np.exp(-(np.sin(ph)/.26)**2)*(.73+.20*np.sin(4*nh+np.sin(ph*.24)))
            sumw+=weight;sumf+=weight*groove
    flow=np.clip((z[idx]-2.47)/1.17,0.0,1.0)*np.clip(sumw/.12,0,1)
    fiss[idx]=(1-flow)*fiss[idx]+flow*sumf/np.maximum(sumw,.00001)
    secondary[idx]*=1-.6*flow
    radial=.5+.5*np.sin(12*x+18*y+1.65*z+np.sin(5*z+2*x))
    speck=.5+.5*np.sin(73*x+93*y+30*z)*np.cos(50*x-29*y+41*z)
    haze=.5+.5*np.sin(3*x+4*y+1.1*z)
    moist=np.clip((.46-z)*.85,0,.26)*(.35+.65*haze)
    high=np.clip(.57+.14*radial+.07*speck+.10*haze-.34*fiss-.13*secondary,0,1)
    rgb=np.zeros((n,n,3),np.float32)
    # Continuous x/y/z field, not painted along UV islands. Angular periodic bands taper through root flares.
    base=np.array([.30,.239,.181]);light=np.array([.425,.360,.292])
    c=base+(light-base)*high[:,None]-.057*fiss[:,None]+.013*np.sin(4.4*x+2.8*y+1.55*z)[:,None]*np.sin(2.8*z+3*r)[:,None]
    c=c*(1-moist[:,None])+np.array([.25,.285,.145])*moist[:,None]
    rgb[mask]=c
    h=np.zeros((n,n),np.float32);h[mask]=.50+.07*speck+.09*radial-.32*fiss-.11*secondary
    for _ in range(7):
        any_mask=mask.copy()
        for ya,yb,xa,xb in [(slice(1,None),slice(None,-1),slice(None),slice(None)),(slice(None,-1),slice(1,None),slice(None),slice(None)),(slice(None),slice(None),slice(1,None),slice(None,-1)),(slice(None),slice(None),slice(None,-1),slice(1,None))]:
            dst=(ya,xa);src=(yb,xb);accept=~any_mask[dst]&mask[src]
            rgb[dst][accept]=rgb[src][accept];h[dst][accept]=h[src][accept];any_mask[dst][accept]=True
        mask=any_mask
    rgb[~mask]=(.33,.26,.20);h[~mask]=.60
    dx=(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))*.39
    dy=(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))*.39
    factor=np.sqrt(1+dx*dx+dy*dy)
    normal=np.stack([.5-.5*dx/factor,.5-.5*dy/factor,.5+.5/factor],axis=-1)
    return image_from('LongRoot-Bark-1K',rgb),image_from('LongRoot-Bark-Normal-1K',normal,True)
bark,grain=bark_bake(wood)
texmat(stone,bark,grain)

def foliage_atlas(n=512):
    U,V=np.meshgrid(np.linspace(-1,1,n),np.linspace(-1,1,n))
    rgb=np.zeros((n,n,4),np.float32)
    pix=(U*U+V*V)*0
    stem=(np.abs(U+0.026*np.sin(3*V))<.021)&(V>-.90)&(V<.79)
    rgb[stem]=(.37,.40,.19,1)
    items=[]
    for i,(z,L,W) in enumerate([(-.58,.46,.115),(-.32,.56,.127),(-.05,.60,.136),(.24,.54,.121),(.49,.43,.105)]):
        for sign in (-1,1):items.append((.018*sign,z,L,W,sign*(.83-.055*i),.55+.035*i))
    items.append((0,.55,.37,.11,.08,.997))
    for ox,oy,L,W,dx,dy in items:
        D=math.hypot(dx,dy);dx/=D;dy/=D
        u=U-ox;v=V-oy;t=(u*dx+v*dy)/L;side=-u*dy+v*dx
        width=np.sin(np.clip(t,0,1)*math.pi)**.72*W*(1+.08*np.sin(t*46)-.06*np.cos(t*73))
        inside=(t>0)&(t<1)&(np.abs(side)<width)
        vein=np.exp(-(side/(.010+.005*t))**2)*.10
        sub=abs(np.sin(115*t+30*np.abs(side)))**16*.027
        noise=.5+.5*np.sin(147*U+121*V)*np.cos(159*V+59*U)
        edge=np.clip(abs(side)/(width+.0001),0,1)
        hue=.49+.08*noise+.15*t+.11*(1-edge)+vein+sub
        col=np.stack([.25*hue+.125,.43*hue+.19,.11*hue+.055,np.ones_like(U)],axis=-1)
        rgb[inside]=col[inside]
    rgb[rgb[...,3]==0,:3]=(.26,.41,.13)
    return image_from('LongRoot-Ash-Foliage',rgb)
atlas=foliage_atlas()
tex,out=texmat(leaves,atlas)
lk=leaves.node_tree.links
gt=leaves.node_tree.nodes.new('ShaderNodeMath');gt.operation='GREATER_THAN';gt.inputs[1].default_value=.44
lk.new(tex.outputs['Alpha'],gt.inputs[0]);lk.new(gt.outputs[0],out.inputs['Alpha'])
leaves.surface_render_method='DITHERED'
if hasattr(leaves,'use_transparency_overlap'):leaves.use_transparency_overlap=False
leaves.use_backface_culling=False

# Original ash sprays replace opaque grey envelopes; seeded, oriented and layered within the same volumes.
rng=random.Random(733)
vs=[];faces=[];uvlist=[];cols=[]
weights=[rx*ry*rz for x,y,z,rx,ry,rz,a0,steps in lobes]
summ=sum(weights);buds=1450
for i,(x,y,z,rx,ry,rz,a0,steps) in enumerate(lobes):
    count=round(buds*weights[i]/summ)
    ca,sa=math.cos(a0),math.sin(a0)
    for index in range(count):
        u=Vector((rng.uniform(-1,1),rng.uniform(-1,1),rng.uniform(-1,1)))
        while u.length_squared>1 or u.length_squared<.024:u=Vector((rng.uniform(-1,1),rng.uniform(-1,1),rng.uniform(-1,1)))
        lx=u.x*rx*.91;ly=u.y*ry*.91
        center=Vector((x+ca*lx-sa*ly,-y+sa*lx+ca*ly,z+u.z*rz*1.04))
        ang=rng.uniform(-math.pi,math.pi)
        a=Vector((math.cos(ang),math.sin(ang),rng.uniform(-.90,.78))).normalized()
        across=Vector((0,0,1)).cross(a).normalized()
        pitch=rng.uniform(-.72,.72);v=(across*math.cos(pitch)+a.cross(across)*math.sin(pitch)).normalized()
        normal=a.cross(v).normalized()
        length=rng.uniform(.36,.79)*(1-.13*abs(u.z));width=length*rng.uniform(.54,.78)
        p0=center-a*length*.50;p1=center+normal*rng.uniform(.028,.081);p2=center+a*length*.50
        n=len(vs);vs.extend([p0-v*width*.38,p0+v*width*.38,p1-v*width*.50,p1+v*width*.50,p2-v*width*.41,p2+v*width*.41])
        for q in [[0,1,3],[0,3,2],[2,3,5],[2,5,4]]:
            faces.append(tuple(n+k for k in q))
            U=[(0,0),(1,0),(0,.5),(1,.5),(0,1),(1,1)]
            uvlist.extend(U[k] for k in q)
        hue=rng.uniform(.76,1.08)
        shade=(hue*(.88+.12*(u.z*.5+.5)),hue,hue*.95,1)
        cols.extend([shade]*6)
mesh=bpy.data.meshes.new('Compound leaflet sprays');mesh.from_pydata(vs,[],faces);mesh.update()
leaf=bpy.data.objects.new('Длинный корень | листовые группы',mesh);bpy.context.collection.objects.link(leaf);leaf.data.materials.append(leaves)
uv=mesh.uv_layers.new(name='Ash atlas')
for i,pos in enumerate(uvlist):uv.data[i].uv=pos
color=mesh.color_attributes.new(name='Color',type='BYTE_COLOR',domain='POINT')
for i,rgba in enumerate(cols):color.data[i].color=rgba
# Multiply by the exported standard glTF vertex color. OpenGL masks this alpha in Godot.
leaves.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.91
bpy.ops.object.select_all(action='DESELECT');wood.select_set(True);leaf.select_set(True)
for o in [wood,leaf]:o.data.calc_loop_triangles();print('CANDIDATE_MESH',o.name,'tris=',len(o.data.loop_triangles))
bpy.ops.export_scene.gltf(filepath=str(p/'assets/long-root-candidate.glb'),export_format='GLB',use_selection=True,export_animations=False,export_draco_mesh_compression_enable=False)
