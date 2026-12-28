import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'pyMLV'))
import numpy as np
from scipy.io import loadmat
from MLVcode.load_mat import load_drawings
from MLVcode.computeMAT import computeMAT
from MLVcode.renderLinedrawing import renderLinedrawing
path=Path(sys.argv[1])
index=int(sys.argv[2])
d=load_drawings(path)[index-1]
im=renderLinedrawing(d, mode="portable")
mat=computeMAT(im,mode="portable")[0]
ref=loadmat(sys.argv[3])
print('FULL',path.name,index,im.shape, 'skeleton pixels', np.sum(mat['skeleton']))
for k,v in mat.items():
    assert v.shape==ref[k].shape
    if k=='AOF':
        print(k,np.max(np.abs(v-ref[k])))
        np.testing.assert_allclose(v,ref[k],rtol=0,atol=1e-9)
    else:
        print(k, np.count_nonzero(v!=ref[k]))
        np.testing.assert_array_equal(v,ref[k])
