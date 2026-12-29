import QtQuick 2.0
import "qrc:/components/icon"
Rectangle {
 id: header
 width: 480
 height: 28
 clip: true
 color: viewstyle.bgcolor.D1
 property var properties
 objectName: properties ? properties["objectName"] : ""
 property bool useVolumeArea
 signal volumeBarClicked()
 signal statusBarClicked()
 MouseArea { anchors.fill: parent }
 onPropertiesChanged: {
  if (properties && properties["objectName"] === "headerArea") {
   useVolumeArea = properties["useVolumeArea"]
   if (voluemeArea.item) volumeAreaBinder.readValues()
   if (statusVolumeBar.item) statusVolumeBarBinder.readValues()
  }
 }
 StatusBar {
  id: status
  anchors.top: parent.top
  singleRow: header.useVolumeArea
  stateIconList: header.properties["stateIconList"]
  isEnableStatusBarMouseArea: header.properties["isEnableStatusBarMouseArea"]
  onStatusBarClicked: header.statusBarClicked()
 }
 Loader {
  id: voluemeArea
  anchors.top: parent.top
  z: 1
  property int leftPad: status.leftUsed
  property int rightPad: status.rightUsed
  source: useVolumeArea ? "VolumeArea.qml" : ""
  onLoaded: {
   if (item) {
    volumeAreaBinder.readValues()
    height = item.height
    width = item.width
   }
  }
  Binding {
   id: volumeAreaBinder
   target: voluemeArea.item
   function readValues() {
    for (var prop in properties) {
     if (prop !== "objectName") {
      property = ""
      value = properties[prop]
      property = prop
     }
    }
   }
  }
  Connections {
   target: voluemeArea.item
   ignoreUnknownSignals: true
   onVolumeBarClicked: header.volumeBarClicked()
  }
 }
 Loader {
  id: statusVolumeBar
  anchors.top: parent.top
  z: 1
  source: !useVolumeArea ? "StatusVolumeBar.qml" : ""
  onLoaded: {
   if (item) {
    statusVolumeBarBinder.readValues()
    height = item.height
    width = item.width
   }
  }
  Binding {
   id: statusVolumeBarBinder
   target: statusVolumeBar.item
   function readValues() {
    for (var prop in properties) {
     if (prop !== "objectName") {
      property = ""
      value = properties[prop]
      property = prop
     }
    }
   }
  }
  Connections {
   target: statusVolumeBar.item
   ignoreUnknownSignals: true
   onStatusBarClicked: header.statusBarClicked()
  }
 }
}