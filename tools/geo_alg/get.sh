R=2026-12-16.0; A=id,names,subtype,class,geometry,bbox
( mkdir -p s2 && cd s2 && python3 ../ov.py $R transportation/segment id,access_restrictions,level_rules,subclass >../seg2.log 2>&1; mv segment.parquet ../seg2.parquet ) &
python3 ov.py $R transportation/segment id,subtype,class,names,geometry,connectors,road_flags,bbox >seg.log 2>&1 &
python3 ov.py $R buildings/building id,names,height,num_floors,class,subtype,geometry,bbox >bld.log 2>&1 &
( python3 ov.py $R places/place id,names,basic_category,confidence,geometry,bbox >pl.log 2>&1; python3 ov.py $R divisions/division id,names,subtype,class,geometry,bbox >div.log 2>&1; for t in water land land_use infrastructure; do python3 ov.py $R base/$t $A >$t.log 2>&1; done ) &
wait; echo done > done.txt
