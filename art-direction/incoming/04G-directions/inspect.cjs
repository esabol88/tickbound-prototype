const {read,groups,cut}=require('./common.cjs')
let a=read('sources/turns.png')
for(let i=0;i<10;i++){console.log(i,...[0,1,2].map(j=>{let f=cut(a,i*48,j*48);return [39,44,46].map(y=>{let str='';for(let x=0;x<48;x++){let c=f.data.readUInt32BE(4*(x+y*48));str+=!(c&255)?' ':c>>>24<35?'x':'O'}return str.search(/\S/)+' '+str.trim()}).join('/')}))}
