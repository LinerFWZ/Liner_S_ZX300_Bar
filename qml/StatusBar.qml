import QtQuick 2.0
import "qrc:/parts"
Rectangle {
id:sb
property bool singleRow:false
width:480
height:28
color:viewstyle.bgcolor.D1
property bool isEnableStatusBarMouseArea
property var stateIconList
property int leftUsed:36
property int rightUsed:46
property int adj:0
property int spIdx:-1
onSingleRowChanged:upd()
signal statusBarClicked()
function upd(){
var t=0,bI=-1,bW=-1,n=rep.count
for(var i=0;i<n;++i){
var it=rep.itemAt(i)
if(!it)continue
var w=it.ew
t+=w
if(it.qn===0&&w>bW){bW=w;bI=i}
}
if(bI<0){
for(var j=0;j<n;++j){
var m=rep.itemAt(j)
if(m&&!m.vis&&m.ew>bW){bW=m.ew;bI=j}
}
}
spIdx=bI
var d=bI>=0?(480-t):0
adj=d
var x=0,lE=0,rS=480
for(var k=0;k<n;++k){
var e=rep.itemAt(k)
if(!e)continue
var kw=(k===bI)?Math.max(0,e.ew+d):e.ew
if(e.vis&&kw>0){
if(k<bI||x<100)lE=x+kw
else if(x<rS)rS=x
}
x+=kw
}
leftUsed=lE>0?lE+6:12
rightUsed=rS<480?480-rS+6:46
}
Row {
id:row
readonly property var qmls:["","icon/StatusIcon.qml","icon/VolumeIcon.qml","icon/VolumeChangeIcon.qml","icon/BatteryRemainingNumIcon.qml","icon/BatteryRemainingImageIcon.qml"]
Repeater {
id:rep
model:stateIconList
onItemAdded:sb.upd()
onItemRemoved:sb.upd()
Loader {
id:ld
property int ix:index
property int qn:QmlIntRole+0
property int rw:ParamIntFrameSize+0
property string im:ParamAnimationImageRole?String(ParamAnimationImageRole):""
readonly property int ew:(sb.singleRow&&(qn===2||qn===3))?0:rw
readonly property bool vis:ew>0&&((qn>=2&&qn<=5)||(qn===1&&im.length>0))
onEwChanged:sb.upd()
onVisChanged:sb.upd()
height:28
width:ix===sb.spIdx?Math.max(0,ew+sb.adj):ew
source:(ew>0&&qn>=1&&qn<=5)?row.qmls[qn]:""
Binding{target:ld.item;when:ld.status==Loader.Ready;property:"animationImage";value:ParamAnimationImageRole}
Binding{target:ld.item;when:ld.status==Loader.Ready;property:"param";value:ParamQvariantRole}
}
}
}
ClickArea {
anchors.fill:parent
enabled:isEnableStatusBarMouseArea
onClicked:statusBarClicked()
Rectangle {
anchors.fill:parent
visible:parent.pressedButton
opacity:0.2
color:"#ffffff"
}
}
}
