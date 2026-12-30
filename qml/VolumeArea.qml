import QtQuick 2.0
import "qrc:/parts"
Loader {
 id: volumeAreaLoader
 readonly property bool showBar:false
 readonly property int rowY: showBar ? 10 : 0
 width: 480
 height: 28 + rowY
 property int volume
 property int maxVolume: 120
 property bool useVolumeArea
 property string outputType
 property string outputTypeText
 property string soundQualityText
 property bool visibleBalanceIcon
 property bool visibleAvlsMark
 property bool isChgPlusVolume
 property bool visibleVolumeChange
 property bool isHighGain
 property int avlsVolumeMax
 property bool isAvlsOn
 property bool isHighResolution
 property bool isVolPopupOpen
 property bool visibleVolumeArea
 property string volumeDisplayType
 property bool isEnableVolumeBarMouseArea
 property var volumeOperateInfo
 readonly property int lPad: (parent && parent.leftPad !== undefined) ? parent.leftPad : 36
 readonly property int rPad: (parent && parent.rightPad !== undefined) ? parent.rightPad : 46
 signal volumeBarClicked()
 Repeater {
  model: volumeOperateInfo
  QtObject {
   property var volume: kVolumeRole
   property var visibleAvlsMark: kVisibleAvlsMarkRole
   onVolumeChanged: volumeAreaLoader.volume = volume
   onVisibleAvlsMarkChanged: volumeAreaLoader.visibleAvlsMark = visibleAvlsMark
  }
 }
 anchors.top: parent.top
 sourceComponent: (useVolumeArea === true) ? volumeArea : null
 visible: visibleVolumeArea
 Component {
  id: volumeArea
  Item {
   width: 480
   height: volumeAreaLoader.height
   VolumeBar {
    id: volumeBar
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    visible: volumeAreaLoader.showBar
    maxValue: volumeAreaLoader.maxVolume
    currentValue: volumeAreaLoader.volume
    visibleAvlsMark: volumeAreaLoader.visibleAvlsMark
    avlsVolumeMax: volumeAreaLoader.avlsVolumeMax
    isAvlsOn: volumeAreaLoader.isAvlsOn
   }
   Item {
    id: mid
    y: volumeAreaLoader.rowY
    height: 28
    anchors.left: parent.left
    anchors.leftMargin: volumeAreaLoader.lPad
    anchors.right: parent.right
    anchors.rightMargin: volumeAreaLoader.rPad
    Image {
     id: outputTypeLabel
     anchors.left: parent.left
     anchors.verticalCenter: parent.verticalCenter
     width: visible ? Math.min(96, sourceSize.width) : 0
     height: 28
     visible: false
     fillMode: Image.Pad
    }
    Row {
     id: rightCluster
     anchors.right: parent.right
     anchors.verticalCenter: parent.verticalCenter
     spacing: 4
     Image {
      id: balanceIcon
      anchors.verticalCenter: parent.verticalCenter
      width: visible ? Math.min(96, sourceSize.width) : 0
      height: 28
      visible: visibleBalanceIcon && !outputTypeLabel.visible && outputType !== "DAC"
      fillMode: Image.Pad
      source: "qrc:/assets/images/ic_volumebar_input_balance.png"
     }
     Image {
      id: avlsMark
      anchors.verticalCenter: parent.verticalCenter
      visible: !volumeBar.visible && visibleAvlsMark && !isVolPopupOpen
      source: "qrc:/assets/images/stat_notify_avls_on.png"
     }
     Item {
      id: volBox
      anchors.verticalCenter: parent.verticalCenter
      height: 28
      visible: volumeIcon.visible || volumeValueText.visible || volumeChange.visible
      width: (volumeIcon.visible ? volumeIcon.width : 0) + (volumeValueText.visible ? volumeValueText.width : (volumeChange.visible ? volumeChange.width : 0))
      Image {
       id: volumeIcon
       width: 28
       height: 28
       anchors.left: parent.left
       anchors.verticalCenter: parent.verticalCenter
       fillMode: Image.PreserveAspectFit
       source: isHighGain ? "qrc:/assets/images/ic_volumebar_input_balance_high.png" : "qrc:/assets/images/ic_volumebar_volume_mark.png"
      }
      SCmnMonospaceLabel {
       id: volumeValueText
       width: 38
       height: 28
       anchors.left: volumeIcon.visible ? volumeIcon.right : parent.left
       anchors.verticalCenter: parent.verticalCenter
       horizontalAlignment: Text.AlignLeft
       verticalAlignment: Text.AlignVCenter
       font.pixelSize: viewstyle.textsize.SS
       color: "#f1f1f1"
      }
      Image {
       id: volumeChange
       width: 38
       height: 28
       anchors.left: volumeIcon.visible ? volumeIcon.right : parent.left
       anchors.verticalCenter: parent.verticalCenter
       fillMode: Image.PreserveAspectFit
       source: isChgPlusVolume ? "qrc:/assets/images/ic_volumebar_volume_plus.png" : "qrc:/assets/images/ic_volumebar_volume_minus.png"
      }
     }
    }
    SCmnLabel {
     id: soundQuality
     height: 28
     anchors.left: outputTypeLabel.visible ? outputTypeLabel.right : parent.left
     anchors.leftMargin: outputTypeLabel.visible ? 6 : 0
     anchors.right: rightCluster.left
     anchors.rightMargin: 6
     anchors.verticalCenter: parent.verticalCenter
     horizontalAlignment: Text.AlignLeft
     verticalAlignment: Text.AlignVCenter
     elide: Text.ElideRight
     font.pixelSize: 16
     font.weight: Font.Normal
     text: soundQualityText
     color: isHighResolution ? viewstyle.textcolor.Y1 : viewstyle.textcolor.L1
    }
   }
   ClickArea {
    anchors.fill: parent
    enabled: volumeAreaLoader.isEnableVolumeBarMouseArea
    onClicked: volumeAreaLoader.volumeBarClicked()
    Rectangle {
     anchors.fill: parent
     visible: parent.pressedButton
     opacity: 0.2
     color: "#ffffff"
    }
   }
   StateGroup {
    states: [
     State {
      when: isVolPopupOpen == true
      PropertyChanges { target: volumeBar; visible: false }
      PropertyChanges { target: volumeIcon; visible: false }
      PropertyChanges { target: volumeValueText; visible: false }
      PropertyChanges { target: volumeChange; visible: false }
     },
     State {
      when: volumeDisplayType == "Numeric"
      PropertyChanges { target: volumeBar; visible: volumeAreaLoader.showBar }
      PropertyChanges { target: volumeIcon; visible: true }
      PropertyChanges { target: volumeValueText; visible: true; text: ("000" + volume).slice(-3) }
      PropertyChanges { target: volumeChange; visible: false }
     },
     State {
      when: volumeDisplayType == "PlusMinus"
      PropertyChanges { target: volumeBar; visible: false }
      PropertyChanges { target: volumeIcon; visible: visibleVolumeChange }
      PropertyChanges { target: volumeValueText; visible: false }
      PropertyChanges { target: volumeChange; visible: visibleVolumeChange }
     },
     State {
      when: volumeDisplayType == "Fixed"
      PropertyChanges { target: volumeBar; visible: false }
      PropertyChanges { target: volumeIcon; visible: false }
      PropertyChanges { target: volumeValueText; visible: false }
      PropertyChanges { target: volumeChange; visible: false }
     }
    ]
   }
   StateGroup {
    states: [
     State {
      when: outputType == "HeadPhone" || outputType == "LineOut" || outputType == "DAC"
      PropertyChanges { target: soundQuality; visible: true }
      PropertyChanges { target: outputTypeLabel; visible: false }
     },
     State {
      when: outputType == "Bluetooth"
      PropertyChanges { target: soundQuality; visible: true }
      PropertyChanges { target: outputTypeLabel; visible: true; source: "qrc:/assets/images/ic_volumebar_output_bluetooth.png" }
     },
     State {
      when: outputType == "USB Audio"
      PropertyChanges { target: soundQuality; visible: true }
      PropertyChanges { target: outputTypeLabel; visible: true; source: "qrc:/assets/images/ic_volumebar_output_usb_audio.png" }
     }
    ]
   }
  }
 }
}
