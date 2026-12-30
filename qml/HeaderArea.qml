import QtQuick 2.0
import "qrc:/components/icon"
Rectangle {
id:header
readonly property bool showBar:false
readonly property int barOff:(useVolumeArea&&showBar)?10:0
width:480
height:28+barOff
clip:true
color:viewstyle.bgcolor.D1
property var properties
objectName:properties?properties["objectName"]:""
property bool useVolumeArea
signal volumeBarClicked()
signal statusBarClicked()
MouseArea{anchors.fill:parent}
onPropertiesChanged:{
if(properties&&properties["objectName"]==="headerArea"){
useVolumeArea=properties["useVolumeArea"]
if(va.item)vb.rv()
if(sv.item)sb.rv()
}
}
StatusBar{
id:status
y:header.barOff
singleRow:header.useVolumeArea
stateIconList:header.properties["stateIconList"]
isEnableStatusBarMouseArea:header.properties["isEnableStatusBarMouseArea"]
onStatusBarClicked:header.statusBarClicked()
}
Loader{
id:va
anchors.top:parent.top
z:1
property int leftPad:status.leftUsed
property int rightPad:status.rightUsed
source:useVolumeArea?"VolumeArea.qml":""
onLoaded:{
if(item){
vb.rv()
height=item.height
width=item.width
}
}
Binding{
id:vb
target:va.item
function rv(){
for(var k in properties){
if(k!=="objectName"){
property=""
value=properties[k]
property=k
}
}
}
}
Connections{
target:va.item
ignoreUnknownSignals:true
onVolumeBarClicked:header.volumeBarClicked()
}
}
Loader{
id:sv
anchors.top:parent.top
z:1
source:!useVolumeArea?"StatusVolumeBar.qml":""
onLoaded:{
if(item){
sb.rv()
height=item.height
width=item.width
}
}
Binding{
id:sb
target:sv.item
function rv(){
for(var k in properties){
if(k!=="objectName"){
property=""
value=properties[k]
property=k
}
}
}
}
Connections{
target:sv.item
ignoreUnknownSignals:true
onStatusBarClicked:header.statusBarClicked()
}
}
}
