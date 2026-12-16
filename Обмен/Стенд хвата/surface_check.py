"""Run in Blender after SurfaceAudit.gd. Counts intersecting triangle pairs."""
from pathlib import Path
from mathutils.bvhtree import BVHTree
import numpy as np
import csv
import struct

def audit(path):
    with path.open('rb') as f, path.with_suffix('.csv').open('w',newline='') as report:
        def count():
            return struct.unpack('<I', f.read(4))[0]
        def read(n, dtype='<f4'):
            return np.frombuffer(f.read(n*4),dtype)
        def array(width, dtype='<f4'):
            return read(count()*width,dtype).reshape(-1,width)
        verts=array(3)
        faces=array(1,'<i4').reshape(-1,3)
        bones=array(1,'<i4').reshape(-1,4)
        weights=array(1).reshape(-1,4)
        pieces={}
        for _ in range(count()):
            name=f.readline().decode().strip()
            pts=array(3)
            pieces[name]=(pts,np.arange(len(pts)).reshape(-1,3).tolist())
        n=count()
        writer=csv.writer(report)
        writer.writerow(['pose','mode','frame',*pieces])
        triangles=faces.tolist()
        cache={}
        rows=[]
        while line:=f.readline():
            key=read((n+len(pieces))*12).tobytes()
            if key not in cache:
                mats=np.frombuffer(key,'<f4').reshape(-1,4,3)
                transforms=np.einsum('ij,ijkl->ikl',weights,mats[bones])
                skinned=np.einsum('ij,ijk->ik',verts,transforms[:,:3])+transforms[:,3]
                tree=BVHTree.FromPolygons(skinned.tolist(),triangles,all_triangles=True)
                result=[]
                for matrix,(points,ids) in zip(mats[n:],pieces.values()):
                    mesh=BVHTree.FromPolygons((points@matrix[:3]+matrix[3]).tolist(),ids,all_triangles=True)
                    result.append(len(tree.overlap(mesh)))
                cache[key]=result
            writer.writerow(line.decode().split()+list(cache[key]))
            rows.append(cache[key])
        assert len(rows)==585
        print(path.name,len(rows),'samples',len(cache),'distinct',list(pieces))
        print('frames with contact',np.count_nonzero(rows,axis=0),'peak pairs',np.max(rows,axis=0))

for i in range(2):
    audit(Path(__file__).parent/'.godot'/f'body{i}.bin')
