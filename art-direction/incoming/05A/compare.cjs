const {read,write,put,cut,blank}=require('./common.cjs')
let b=blank(144,96)
for(let r=0;r<2;r++){
put(b,cut(read('../04G-attack/sheets/Captain.png'),24,16+64*r),0,r*48)
for(let [i,n] of ['Sword-Recruit','Sword-Captain'].entries())put(b,cut(read('walk/'+n+'.png'),0,48*(1+r*2)),48*(1+i),r*48)}
write(b,'Blades.png')
