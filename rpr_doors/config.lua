-- Mission Row, standardbygningen med Assers modeller.
-- Koordinatreference https://github.com/esx-community/esx_doorlock/blob/master/config.lua
Config = {Perm='police.menu',Doors={}}
local function door(id,label,locked,radius,...)
    Config.Doors[#Config.Doors+1]={id='asser_'..id,label=label,locked=locked,dist=radius,doors={...}}
end
door('front','Hovedindgang',false,2.4,{'v_ilev_ph_door01',434.7,-980.6,30.8},{'v_ilev_ph_door002',434.7,-983.2,30.8})
door('office','Kontor',true,1.8,{'v_ilev_ph_gendoor002',447.2,-980.6,30.6})
door('hall','Personalegang',true,1.8,{'v_ilev_ph_gendoor004',449.6,-986.4,30.6})
door('roof','Tag',true,1.8,{'v_ilev_gtdoor02',464.3,-984.6,43.8})
door('armory','Våbenkammer',true,1.8,{'v_ilev_arm_secdoor',461.2,-985.3,30.8})
door('security','Sikkerhedsdør',true,1.8,{'v_ilev_arm_secdoor',452.6,-982.7,30.6})
door('stairs','Trappe',true,2,{'v_ilev_ph_gendoor005',443.9,-989.0,30.6},{'v_ilev_ph_gendoor005',445.3,-988.7,30.6})
local function cell(id,x,y)
    door('cell'..id,id==0 and 'Arrestindgang' or 'Celle '..id,true,1.5,{'v_ilev_ph_cellgate',x,y,24.9})
end
cell(0,463.8,-992.6)
cell(1,462.3,-993.6)
cell(2,462.3,-998.1)
cell(3,462.7,-1001.9)
door('rear','Arrestudgang',true,1.8,{'v_ilev_gtdoor',463.4,-1003.5,25.0})
door('yard','Gård',true,2.4,{'v_ilev_rc_door2',467.3,-1014.4,26.5},{'v_ilev_rc_door2',469.9,-1014.4,26.5})
door('gate','Port',true,5,{'hei_prop_station_gate',488.8,-1017.2,27.1})
