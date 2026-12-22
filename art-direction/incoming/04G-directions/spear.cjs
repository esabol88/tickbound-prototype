// Hand-pixeled side stance correction for Spear Watch. Screen coordinates on a 48px cell.
module.exports=function(a,j,bob,set){
 const right=j===0, shaft=right?37:10,dir=right?1:-1
 const p=[0x130c11ff,0x3c1915ff,0x73341cff,0xb56125ff,0xe8a039ff,0xffd066ff,0xffeac2ff,0xf6b181ff,0xd57b4aff,0x8a422eff,0x41343bff,0x856766ff,0xc5aa9dff,0xfde8cfff,0x89212aff,0xd13b2cff]
 function pixel(x,y,v){set(a,x,y+bob,v)}
 function grid(x,y,lines,d=1){lines.forEach((line,v)=>[...line].forEach((s,u)=>{if(s!==' ')pixel(x+u*d,y+v,p[parseInt(s,16)])}))}
 // Rebuild helmet rim, elbow and coat where the old rear grip was.
 if(right){
 for(let y=2;y<=39;y++)for(let x=13;x<=(y<11?19:y<17?17:y<23?18:y<29?18:y<35?21:18);x++)pixel(x,y,0)
 grid(19,8,[' 0',' 0','0a','0b','0b','0c','0a','00'])
 grid(16,14,[' 00a','0bba','0aa0','0002','  02','  01','  00'])
 grid(18,22,[' 00',' 00',' 0b','0ab','0aa','00a',' 00'])
 grid(18,28,[' 0000','0aab0','0bbb0','0aa10','01a10','01100','00e10','0ee2','0e1','01a','0bc','000'])
 }else{
 for(let y=2;y<=39;y++)for(let x=y<10?30:y<17?32:y<22?31:y<27?30:y<34?29:y<41?31:32;x<38;x++)pixel(x,y,0)
 grid(29,8,['0','0','a0','ba0','ab0','ba0','a00','ba0','000','10','20','10','00'])
 grid(28,26,['00','00','00','a0','10','10','10','100','ee0','1e0','110','a00','aa0','000'])
 }
 // Shaft rests forward of the face, in the anatomical right hand.
 for(let y=13;y<=44;y++)grid(shaft-1,y,[y===44?'000':'0320'])
 grid(shaft-3,2,['   0','  0d0','  0d0',' 0cdB0',' 0cda0','0bcdbb0','0acdba0',' 0acb0','  000','  0450','  0230','  0550','  0000'])
 if(right){
 grid(20,27,['  00000',' 0bba0   000000',' 0cba000ab0aa10',' 0bba0bcbb0bb10',' 0aa10aaaa0aa10','  0110111101100','   01110000000'])
 }else{
 grid(19,27,[' 00000','0aa0000','0bb0ab0','0aa0ba0','0110110',' 00000'],-1)
 }
 grid(shaft-3*dir,26,[' 00000','0877780','0767770','0878870','0777780','0988890',' 00000'],dir)
}
