import sys
sys.path.insert(0, "pyMLV")
from preview.thin import thin
from MLVcode.computeGradientVectorField import computeGradientVectorField
from MLVcode.computeAOF import computeAOF
from MLVcode.sample_sphere_2D import sample_sphere_2D
import numpy as np
from scipy.io import loadmat
for k in range(1,9):
    r=loadmat('trial%d.mat'%k,mat_dtype=True)
    b=~thin(~r['a'])
    d,ix=computeGradientVectorField(b)
    f=computeAOF(d,ix,sample_sphere_2D(60),1)
    s=thin(f>=18)
    print("PROBE",k,"boundary",np.sum(b!=r['b']),"index",np.sum(ix%131*79+ix//131+1!=r['ix']),"distance",np.sum(d.astype(np.float32)!=r['d']),"flux",np.sum(abs(f-r['f'])>1e-9), np.max(abs(f-r['f'])), "threshold",np.sum((f>=18)!=(r['f']>=18)))
