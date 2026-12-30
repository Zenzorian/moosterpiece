# Shared: the views and the camera. World: X right, Y up, Z as in the viewer; unit = a pixel at the middle of the turn.
import os,numpy as np
G=os.environ['WORK']+'/' # the steps leave their files here
CX,CY=441.,343.5
def frame(el,az): # right, up, back (towards the viewer)
    e,a=np.radians(el),np.radians(az);b=np.array([np.cos(e)*np.cos(a),np.sin(e),np.cos(e)*np.sin(a)]);r=np.cross([0,1,0],b);r/=np.linalg.norm(r);return np.array([r,np.cross(b,r),b])
def project(P,F,f,cx=CX,cy=CY):
    q=P@F.T.astype(P.dtype);w=f/(f-q[...,2]);return cx+q[...,0]*w,cy-q[...,1]*w,q[...,2]
# The cat's own frame: X right, Y forward, Z up. FACING is where a camera sees it from the front.
F_=1726.5;FACING=39.;TILT={0:0.,35:35.1,-30:-30.05}
_a=np.radians(FACING);CAT=np.array([[-np.sin(_a),0,np.cos(_a)],[np.cos(_a),0,np.sin(_a)],[0,1,0]]) # rows: right, forward, up in the viewer's axes
def frames(A):return [frame(TILT[int(e)],a)@CAT.T for e,a in A] # each row in the cat's frame
def bilinear(I,x,y): # I h,w or h,w,c; outside the picture gives nan
    h,w=I.shape[:2];ok=(x>=0)&(x<w-1)&(y>=0)&(y<h-1);xi=np.where(ok,x,0).astype(np.int32);yi=np.where(ok,y,0).astype(np.int32);a=(np.where(ok,x,0)-xi).astype(np.float32);b=(np.where(ok,y,0)-yi).astype(np.float32)
    if I.ndim==3:a,b=a[:,None],b[:,None]
    return (I[yi,xi]*(1-a)+I[yi,xi+1]*a)*(1-b)+(I[yi+1,xi]*(1-a)+I[yi+1,xi+1]*a)*b,ok
def signed(m,R=10): # distance to the outline in pixels, plus inside, no farther than R
    def far(b): # squared distance to the nearest true pixel
        g=np.where(b,0.,1e4).astype(np.float32);o=g.copy()
        for d in range(1,R+1):o=np.minimum(o,np.minimum(np.roll(g,d,0),np.roll(g,-d,0))+d*d)
        q=o.copy()
        for d in range(1,R+1):q=np.minimum(q,np.minimum(np.roll(o,d,1),np.roll(o,-d,1))+d*d)
        return np.minimum(np.sqrt(q),R)
    return np.where(m,far(~m)-.5,.5-far(m)).astype(np.float32)
