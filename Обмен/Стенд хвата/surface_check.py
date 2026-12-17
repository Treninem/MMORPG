"""Run in Blender after SurfaceAudit.gd. Counts intersecting triangle pairs."""
from pathlib import Path
from mathutils.bvhtree import BVHTree
import numpy as np
import csv
import struct
import sys

ranged="--ranged" in sys.argv
prefix=("walkshot" if "--walk" in sys.argv else "shot") if ranged else "body"

def audit(path):
    with path.open('rb') as f, path.with_suffix('.csv').open('w',newline='') as report:
        def count():
            return struct.unpack('<I', f.read(4))[0]
        def read(n, dtype='<f4'):
            return np.frombuffer(f.read(n*4),dtype)
        def array(width, dtype='<f4'):
            return read(count()*width,dtype).reshape(-1,width)
        meshes={}
        pieces={}
        for _ in range(count()):
            name=f.readline().decode().strip()
            pts=array(3)
            pieces[name]=(pts,np.arange(len(pts)).reshape(-1,3).tolist())
        writer=csv.writer(report)
        writer.writerow(['pose','mode','tick_60hz',*pieces])
        cache={}
        assert len(pieces)==11
        expected={(pose, mode, f) for pose, end in enumerate((100,80,92))
                  for mode in range(15) for f in range(end+1)}
        if ranged:expected={(0,10,f) for f in range(175)}
        rows=[]
        while line:=f.readline():
            expected.remove(tuple(map(int,line.split())))
            mid=struct.unpack('<Q',f.read(8))[0]
            if mid not in meshes:
                xyz=array(3)
                ids=array(1,'<i4').reshape(-1,3)
                assert len(ids)>0 and np.isfinite(xyz).all()
                meshes[mid]=(xyz, ids)
            data=read(len(pieces)*12)
            key=(mid,data.tobytes())
            if key not in cache:
                mats=data.reshape(-1,4,3)
                xyz,ids=meshes[mid]
                tree=BVHTree.FromPolygons(xyz.tolist(),ids.tolist(),all_triangles=True)
                result=[]
                for matrix,(points,ids) in zip(mats,pieces.values()):
                    mesh=BVHTree.FromPolygons((points@matrix[:3]+matrix[3]).tolist(),ids,all_triangles=True)
                    result.append(len(tree.overlap(mesh)))
                cache[key]=result
            writer.writerow(line.decode().split()+list(cache[key]))
            rows.append(cache[key])
        assert not expected, len(expected)
        print(path.name,len(rows),'samples',len(cache),'distinct',list(pieces))
        print('frames with contact',np.count_nonzero(rows,axis=0),'peak pairs',np.max(rows,axis=0))

        return bool(np.any(rows))

errors=[]
for i in range(2):
    errors.append(audit(Path(__file__).parent/'.godot'/f'{prefix}{i}.bin'))
if any(errors):raise RuntimeError('Cloth contacts detected')
