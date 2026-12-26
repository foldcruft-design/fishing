"""Bake watertight neoprene fishing gloves from anatomical volumes, in millimetres."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from skimage.measure import marching_cubes
from struct import pack

folder=Path(__file__).resolve().parents[1]/'assets/hd'
folder.mkdir(exist_ok=True,parents=True)
for pose in ('grip','cup','crank'):
    step=2.
    origin=np.array([-80,-110,-110],dtype=np.float32)
    dims=(95,90,135)
    field=np.full(dims,100,np.float32)
    def capsule(a,b,k=4):
        a,b=np.array(a,dtype='f'),np.array(b,dtype='f')
        pad=max(a[3],b[3])+k+6
        lo=np.maximum(0,np.floor((np.minimum(a[:3],b[:3])-origin-pad)/step).astype(int))
        hi=np.minimum(dims,np.ceil((np.maximum(a[:3],b[:3])-origin+pad)/step).astype(int))
        sl=tuple(map(slice,lo,hi))
        p=np.ogrid[sl]
        v=b-a
        q=[p[i].astype('f')*step+origin[i]-a[i] for i in range(3)]
        t=np.clip(sum(q[i]*v[i] for i in range(3))/max(1,v[:3]@v[:3]),0,1)
        d=np.sqrt(sum((q[i]-v[i]*t)**2 for i in range(3)))-a[3]-v[3]*t
        prev=field[sl]
        field[sl]=np.minimum(prev,d)-np.maximum(k-np.abs(d-prev),0)**2/(4*k)
    def chain(points,k=4):
        for a,b in zip(points,points[1:]):capsule(a,b,k)
    if pose=='cup':
        # Palm facing up. Fingers wrap behind fish, thumb supports near flank.
        for j in range(4):
            x=(j-1.5)*20
            z=[-61,-70,-63,-49][j]
            r=[10,10.4,9.7,8.8][j]
            chain([(32+x*.48,-33,105,19),(14+x*.75,-16,48,18),(x,0,0,14),(x-2,9,-30,r),(x-3,26,z*.78,r*.94),(x-5,49,z,r*.78)],3)
        chain([(5,-15,63,18),(-21,1,39,16),(-34,19,32,13),(-36,39,32,11),(-30,56,31,9)],6)
    else:
        f=1 if pose=='grip' else .68
        for j in range(4):
            z=(j-1.5)*21
            r=[10.4,10.5,9.7,8.8][j]
            chain([(43+z*.44,-23,108,19),(42+z*.34,-21,58,18),(33*f+4,-13,z,15),(24*f,-28*f,z,12),(0,-34*f,z-2,r),(-23*f,-23*f,z-3,r*.97),(-30*f,1,z-4,r*.89),(-20*f,(20-j*2)*f,z-3,r*.78)],3.8)
        chain([(48,-12,56,17),(39*f,8,29,17),(29*f,23,5,14),(13*f,30,-15,12),(-7*f,29,-25,10)],5)
    v,faces,n,_=marching_cubes(gaussian_filter(field,.87),level=0)
    # skimage normals point inside for a negative interior.
    v=(v*step+origin)/1000.
    with (folder/(pose+'.glove')).open('wb') as out:
        out.write(pack('<II',len(v),len(faces)*3))
        out.write(v.astype('<f4').tobytes())
        out.write((-n).astype('<f4').tobytes())
        out.write(faces[:,::-1].astype('<i4').tobytes())
    print(pose,len(v),len(faces))
