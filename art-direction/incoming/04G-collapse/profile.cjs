const {read,names}=require('../04G-directions/common.cjs')
for(let dir of process.argv.slice(2)){
let max=0,up=0,who='',count=0
for(let n of names){
let a=read(dir+'/'+n+'.png')
for(let r=0;r<2;r++)for(let x=-12;x<=5;x++){
let prev
for(let k=6;k<10;k++){
let y=0;while(y<64&&!a.data[4*((64*r+y)*960+96*k+48+(r?-x:x))+3])y++
if(prev!==undefined){let delta=y-prev;if(delta<0)up++
if(Math.abs(delta)>1)count++
if(Math.abs(delta)>max){max=Math.abs(delta);who=[n,r,x,k,delta]}}
prev=y
}}}
console.log(dir,max,who,count,up)
if(dir==="sheets")require("assert")(max<=1&&up===0)
}
