import pyarrow as pa,pyarrow.fs as fs,pyarrow.dataset as ds,pyarrow.compute as pc,os,sys,time,pyarrow.parquet as pq
from urllib.parse import urlparse
import subprocess,re
rel=sys.argv[1]; theme,typ=sys.argv[2].split('/'); cols=sys.argv[3].split(',') if len(sys.argv)>3 and sys.argv[3] else None
fs.initialize_s3(fs.S3LogLevel.Fatal); fs.finalize_s3 if 0 else None
p=urlparse(os.environ.get('HTTPS_PROXY') or os.environ['https_proxy'])
s3=fs.S3FileSystem(anonymous=True,region='us-west-2',proxy_options=dict(scheme=p.scheme,host=p.hostname,port=p.port,**({'username':p.username,'password':p.password} if p.username else {})),tls_ca_file_path=os.environ.get('SSL_CERT_FILE','/root/.ccr/ca-bundle.crt'))
B=(6.495,36.215,6.725,36.425); f=(pc.field('bbox','xmin')<B[2])&(pc.field('bbox','xmax')>B[0])&(pc.field('bbox','ymin')<B[3])&(pc.field('bbox','ymax')>B[1])
t=time.time(); d=ds.dataset(f'overturemaps-us-west-2/release/{rel}/theme={theme}/type={typ}/',filesystem=s3,format='parquet'); print(typ,len(d.files),'files',d.schema.names,round(time.time()-t),flush=True)
T=d.to_table(columns=cols,filter=f); pq.write_table(T,f'{typ}.parquet'); print(typ,T.num_rows,round(time.time()-t))
