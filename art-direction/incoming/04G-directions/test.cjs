const {names,read,cut,groups}=require('./common.cjs'),assert=require('assert'),hash=a=>require('crypto').createHash('sha256').update(a).digest('hex')
for(let [i,n] of names.entries()){
let a=read('sheets/'+n+'.png'),f=read('../04G-motion'+(i<5?'':'-B')+'/'+n+'.png')
assert(a.width===432&&a.height===192)
let max=0,poses=[]
for(let r=0;r<4;r++){
let uniq=new Set()
for(let k=0;k<9;k++){
 let b=cut(a,k*48,r*48),g=groups(b)
 assert.equal(g.length,1);let {l,r:right,b:end,t}=g[0]
 assert(l>0&&right<47&&end===46&&t>0,n+' '+r+' '+k+' '+[l,right,t,end])
 for(let j=3;j<b.data.length;j+=4)assert([0,255].includes(b.data[j]))
 if(!r)assert(cut(f,Math.max(0,k-1)*48,k?48:0).data.equals(b.data))
 if(k)uniq.add(hash(b.data))
}
poses.push(uniq.size)
}
console.log(n,poses.join('/'),hash(a.data))
}
