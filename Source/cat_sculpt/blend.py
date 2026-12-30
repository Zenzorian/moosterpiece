# The finished sculpt as a Blender file in centimetres, like Source/cats.py: X right, Y forward, Z up, paws on the ground. -- mesh.npz out.blend
import bpy,sys,numpy as np
src,dst=sys.argv[sys.argv.index('--')+1:][:2];d=np.load(src);V,Q=d['v'].astype(np.float64),d['q'];HIGH=26. # the back over the hips, with the hair
low=V[:,2].min();back=V[(V[:,1]>-160)&(V[:,1]<-80)&(abs(V[:,0])<20),2].max()-low;V=(V-[0,0,low])*HIGH/back
bpy.ops.wm.read_factory_settings(use_empty=True);m=bpy.data.meshes.new('CatGingerHigh');m.vertices.add(len(V));m.vertices.foreach_set('co',V.astype(np.float32).ravel());m.loops.add(Q.size);m.loops.foreach_set('vertex_index',Q.astype(np.int32).ravel());m.polygons.add(len(Q));m.polygons.foreach_set('loop_start',np.arange(0,Q.size,4,dtype=np.int32));m.update(calc_edges=True);m.shade_smooth();assert not m.validate(verbose=True)
o=bpy.data.objects.new('CatGingerHigh',m);bpy.context.scene.collection.objects.link(o);bpy.ops.wm.save_as_mainfile(filepath=dst,compress=True);print('SEE',len(V),'points, cm:',np.ptp(V,axis=0).round(1))
