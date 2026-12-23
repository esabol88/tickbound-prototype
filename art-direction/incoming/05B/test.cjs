const {read,cut,groups,blank,put,write,names}=require('./common.cjs'),assert=require('assert')
let board=blank(336,192),count=0
for(let [i,n] of ['Clan-Sword-Guard',...names,'Captain'].entries()){
let a=read((i===0||i===6?'../04G-directions/sheets/':'walk/')+n+'.png')
for(let r=0;r<4;r++)put(board,cut(a,0,48*r),48*i,48*r)
if(!i||i===6)continue
for(let [dir,w,h,rows,cols] of [['walk',48,48,4,9],['hit',48,48,4,8],['collapse',96,64,2,10]]){
let b=read(dir+'/'+n+'.png');assert(b.width===w*cols&&b.height===h*rows)
for(let r=0;r<rows;r++)for(let k=0;k<cols;k++){
let f=cut(b,k*w,r*h,w,h),g=groups(f)
if(!k||dir==='hit'&&k===7)assert(cut(f,w/2-24,h-48).data.equals(cut(a,0,48*(rows===2?1+2*r:r)).data))
assert(g.length===1&&g[0].t>0&&g[0].b<h-1&&g[0].l>0&&g[0].r<w-1,[n,dir,r,k].join())
count++
}}}
write(board,'Scale.png');console.log(count)
for(let n of names){
let a=read('walk/'+n+'.png')
for(let r=0;r<4;r++){
let base=groups(cut(a,0,r*48))[0].ps.length
for(let k=1;k<=8;k++){
let ratio=groups(cut(a,k*48,r*48))[0].ps.length/base
assert(ratio>.84&&ratio<1.16,[n,r,k,ratio].join())
}}}
