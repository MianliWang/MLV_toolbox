"""Report all strict differences before changing either implementation."""
from collections import Counter
from pathlib import Path
import sys
import numpy as np
from scipy.io import loadmat
sys.path.insert(0, "pyMLV/tests")
from compare_geometry import computeContourProperties, measurements, flatten
samples=loadmat('dataSets/Snodgrass_Vanderwart/Snodgrass_Vanderwart.mat')['vecLD'].ravel(order='F')
g=loadmat('geometry.mat',mat_dtype=True)['reference'].ravel(order='F')
h=loadmat('stats.mat',mat_dtype=True)['reference'].ravel(order='F')
from MLVcode.getContourPropertiesStats import getContourPropertiesStats
fail=Counter()
maxima=Counter()
for n,(a,r,t) in enumerate(zip(samples,g,h,strict=True),1):
    d=computeContourProperties({key:a[key] for key in ("numContours","contours","imsize")})
    getContourPropertiesStats(d)
    fields=measurements(d)
    for name,x in fields.items():
        x=np.asarray(x,dtype=float).ravel()
        y=np.asarray(r[name],dtype=float).ravel()
        if x.shape!=y.shape:
            print('SHAPE',n,name,x.shape,y.shape)
            fail[name]+=1
            continue
        delta=np.abs(x-y)
        maxima[name]=max(maxima[name],float(delta.max(initial=0)))
        if not np.all(delta<=1e-8):
            k=int(delta.argmax())
            print('STRICT',n,name,k,x[k],y[k],delta[k],'relative',delta[k]/max(1.,abs(y[k])))
            fail[name]+=1
    if not np.array_equal(t['junctionAngleHistogram'].ravel(),d['junctionAngleHistogram'].ravel()):
        print('HIST',n,'Python',d['junctionAngleHistogram'].ravel().tolist(),'MATLAB',t['junctionAngleHistogram'].ravel().tolist())
        for i,(x,y) in enumerate(zip(fields['minAngle'],r['minAngle'].ravel(),strict=True)):
            if abs(x-round(x/15)*15)<1e-9:
                print('MIDPOINT',n,i+1,'Python',format(x,'.17g'),'MATLAB',format(y,'.17g'))
print('MAXIMA',dict(maxima))
print('STRICT DIFFERENCES',dict(fail))
