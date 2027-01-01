# stage A (Blender): downloaded model -> triangle soup in game axes (x right, y up, front -z) + materials + textures
import bpy,sys,os,json,numpy as np
src,out=sys.argv[1],sys.argv[2]; only=sys.argv[3] if len(sys.argv)>3 else ''; rx=float(os.environ.get('RX','0')); yaw=float(os.environ.get('YAW','0')); drop=os.environ.get('DROP','')
import re,math
from mathutils import Matrix
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src); sc=bpy.context.scene; os.makedirs(out,exist_ok=True)
pre=Matrix.Rotation(math.radians(yaw),4,'Z')@Matrix.Rotation(math.radians(rx),4,'X')
M=[o for o in sc.objects if o.type=='MESH' and not(drop and re.search(drop,o.name))]
if only:
    cs={}
    for o in M:
        if o.parent and o.parent.name.lower().endswith(' body'): cs[o.parent.name.lower()[:-5]]=np.array(o.matrix_world.translation)[:2]
    def own(o):
        if o.parent and o.parent.name.lower().endswith(' body'): return o.parent.name.lower()[:-5]==only
        if 'whee' not in o.name.lower(): return False
        p=np.array(o.matrix_world.translation)[:2]; return min(cs,key=lambda k:np.linalg.norm(cs[k]-p))==only
    M=[o for o in M if own(o)]
P,N,U,I=[],[],[],[]; mats={}
for o in M:
    me=o.data; me.calc_loop_triangles(); n=len(me.loop_triangles)
    if not n: continue
    v=np.empty(len(me.vertices)*3,'f4'); me.vertices.foreach_get('co',v); v=v.reshape(-1,3); li=np.empty(n*3,'i4'); me.loop_triangles.foreach_get('loops',li); vi=np.empty(n*3,'i4'); me.loop_triangles.foreach_get('vertices',vi); mi=np.empty(n,'i4'); me.loop_triangles.foreach_get('material_index',mi)
    cn=np.empty(len(me.loops)*3,'f4'); me.corner_normals.foreach_get('vector',cn); cn=cn.reshape(-1,3)[li]; uv=np.zeros((n*3,2),'f4')
    if me.uv_layers: q=np.empty(len(me.loops)*2,'f4'); me.uv_layers[0].data.foreach_get('uv',q); uv=q.reshape(-1,2)[li]
    W=np.array(pre@o.matrix_world); p=v[vi]@W[:3,:3].T+W[:3,3]; nn=cn@np.linalg.inv(W[:3,:3]); nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9
    if np.linalg.det(W[:3,:3])<0: f=np.arange(n*3).reshape(-1,3)[:,[0,2,1]].ravel(); p,nn,uv=p[f],nn[f],uv[f]
    ids=np.array([mats.setdefault(s.material.name if s.material else '-',len(mats)) for s in o.material_slots] or [mats.setdefault('-',len(mats))]); I.append(ids[np.clip(mi,0,len(ids)-1)]); P.append(p); N.append(nn); U.append(uv)
ax=lambda a:np.stack([-a[:,0],a[:,2],a[:,1]],1)
P=ax(np.concatenate(P)); N=ax(np.concatenate(N)); U=np.concatenate(U); I=np.concatenate(I); J=[]
for k in mats:
    m=bpy.data.materials.get(k); b=next((x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'),None) if m and m.node_tree else None; d=dict(name=k,col=[.5]*3,m=0,r=.6,a=1,tex='')
    if b:
        g=lambda s:b.inputs[s].default_value; d.update(col=[float(x) for x in g('Base Color')[:3]],m=.5 if b.inputs['Metallic'].is_linked else float(g('Metallic')),r=.5 if b.inputs['Roughness'].is_linked else float(g('Roughness')),a=float(g('Alpha')))
        if b.inputs['Base Color'].is_linked:
            q=[b.inputs['Base Color'].links[0].from_node]; im=None
            while q and not im:
                x=q.pop(0)
                if x.type=='TEX_IMAGE': im=x.image
                else: q+=[l.from_node for i in x.inputs for l in i.links]
            if im and im.size[0]>0: d['tex']=re.sub(r'\W','_',k)+'.png'; im.filepath_raw=os.path.join(out,d['tex']); im.file_format='PNG'; im.save()
    J.append(d)
np.savez(os.path.join(out,'soup.npz'),P=P.astype('f4'),N=N.astype('f4'),U=U,I=I); json.dump(J,open(os.path.join(out,'mats.json'),'w'),indent=1); print('DUMP',out.split('/')[-1],len(I),P.min(0).round(2),P.max(0).round(2))
