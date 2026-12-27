"""Bake watertight neoprene fishing gloves from anatomical volumes, in millimetres."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from skimage.measure import marching_cubes
from struct import pack

folder=Path(__file__).resolve().parents[1]/'assets/hd'
folder.mkdir(exist_ok=True,parents=True)
for pose in ('grip','cup','crank'):
    step=1.6
    origin=np.array([-110,-99,-91],dtype=np.float32)
    dims=(139,109,153)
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
    elif pose=='grip':
        # The reel foot runs through the gap between middle and ring fingers.
        chain([(65,-20,84,24),(49,-14,48,25),(37,-2,22,18),(33,-3,-23,14)],8)
        chain([(51,-28,65,21),(32,-20,33,16),(27,-16,-25,12)],7)
        for j,(z,r) in enumerate([(-34,9.3),(-13.5,9.9),(13.5,9.2),(32,8.1)]):
            curl=[1.,1.,.96,.79][j]
            chain([(44,-9,34+j*9,13),(35,-10,z+6,12),(24,-19,z,10.6),
                   (8,-22,z,r),(-8,-21,z,r),(-19,-12,z-1,r*.97),
                   (-21,1,z-2,r*.92),(-16,14*curl,z-4,r*.83),(-9,19*curl,z-4,r*.74)],2.3)
        # Thenar pad and opposed thumb alongside the front lock nut
        chain([(47,-3,40,18),(34,11,20,16),(20,21,-1,13.4),(10,22,-23,11.1),
               (-1,21,-40,10),(-9,17,-52,8.6)],5)
    else:
        # Left hand in knob coordinates, spindle along +X. The pad and thumb
        # straddle the knob, with the three unused fingers flexed into the palm.
        chain([(-62,-27,80,24),(-53,-24,49,26),(-44,-19,20,23),(-38,-13,-5,18)],8)
        chain([(-60,-43,53,18),(-43,-47,15,16),(-38,-35,-5,14)],7)
        chain([(-51,-10,36,19),(-39,4,22,16),(-24,14,14,13),
               (-10,18,8,11),(2,17,1,9.6),(8,15,-5,8.2)],5)
        chain([(-44,-13,1,14),(-31,-13,-14,11),(-13,-12,-20,9.7),
               (1,-13,-14,9.2),(5,-16,-1,8.6),(1,-14,7,7.8)],2.6)
        for j in range(3):
            y=-32-j*14
            z=j*13
            r=9.7-j*.8
            chain([(-54,y*.74,36,13),(-42,y,-8+z,12),(-29,y-1,-14+z,r+1),
                   (-15-j*3,y,-9+z,r),(-12-j*3,y+1,6+z,r*.93),
                   (-20-j*4,y+4,15+z,r*.83),(-31,y+6,15+z,r*.72)],2.4)
    if pose=='grip':
        # Clearance for the 22 mm seat and the stem.
        x,y,z=np.ogrid[tuple(slice(0,d) for d in dims)]
        x,y,z=[a.astype('f')*step+v for a,v in zip((x,y,z),origin)]
        np.maximum(field,11.1-np.sqrt(x*x+y*y),out=field)
        np.maximum(field,np.minimum(-y,6.6-np.sqrt(x*x+z*z*.54)),out=field)
    v,faces,n,_=marching_cubes(gaussian_filter(field,.72),level=0)
    # skimage normals point inside for a negative interior.
    v=(v*step+origin)/1000.
    with (folder/(pose+'.glove')).open('wb') as out:
        out.write(pack('<II',len(v),len(faces)*3))
        out.write(v.astype('<f4').tobytes())
        out.write((-n).astype('<f4').tobytes())
        out.write(faces[:,::-1].astype('<i4').tobytes())
    print(pose,len(v),len(faces))
