U='ual1/glTF/AnimationLibrary_Godot_Standard.gltf|'
L=lambda s,a=0,b=1e9,lo=6,hi=12,**k:dict(src=s,k='loop',rng=(a,b),lo=lo,hi=hi,**k); O=lambda s,a,n,**k:dict(src=s,k='once',cut=(a,n),**k)
CLIPS=dict(salsa=L('60_01',7.5,18.5,5,10),salsa2=L('61_08'),lambada=L('55_02',lo=2.5,hi=8),whirl=L('55_01'),charles=L('93_03',0.5,9,1.5,4),charles2=L('93_08',0.5,9,1.5,5),indian=L('94_01'),indian2=L('94_05'),
 mac=L('143_35',lo=5,hi=10),chick=L('143_34',lo=3,hi=7),russ=L('90_30',4.2,9.6,1.2,5),robot=L('120_21',9,20.5,4,10),twist=L('141_12',0.5,4.4,1.2,3.4),party=L('111_05',0.5,5.4,2,4.8),party2=L('113_04',0.5,7,2.5,6),club=dict(src=U+'Dance_Loop',k='loop'),
 mick=O('120_05',1.2,9.8),moon=O('90_32',1.9,4.1),brk=O('90_28',2.1,4.2),brk2=O('85_14',2.0,20.5),mj=O('131_01',0.6,6.6),flip=O('87_03',0.8,1.2),wheel=O('49_06',0.9,3.0),bow=O('111_02',0.7,2.5),
 **{k:dict(src=U+v,k='loop') for k,v in dict(talk='Idle_Talking_Loop',walk='Walk_Loop',jog='Jog_Fwd_Loop',sprint='Sprint_Loop',aim='Pistol_Idle_Loop').items()},**{k:dict(src=U+v,k='once') for k,v in dict(shoot='Pistol_Shoot',swing='Sword_Attack').items()})
