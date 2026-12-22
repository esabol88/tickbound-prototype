const {names,read,cut,groups}=require('../04G-directions/common.cjs'),assert=require('assert')
for(let n of names){
let b=read('sheets/'+n+'.png'),a=read('../04G-directions/sheets/'+n+'.png')
assert(b.width===960&&b.height===128)
for(let r=0;r<2;r++){
assert(cut(b,24,16+64*r).data.equals(cut(a,0,r?144:48).data))
for(let k=0;k<10;k++){
let cell=cut(b,k*96,r*64,96,64),g=groups(cell)
assert(g.length===1&&g[0].b===62&&g[0].l>0&&g[0].r<95&&g[0].t>0)
if(k>=4)assert(cell.data[4*(59*96+48+(r?12:-12))+3]===255)
}}}
console.log('200 cells passed, 120 heel contacts')
