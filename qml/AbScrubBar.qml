import QtQuick 2.3
import QtQuick.Controls 1.2
import QtQuick.Controls.Styles 1.2
import "qrc:/parts"
import "qrc:/components"
Item {
 id: base
 readonly property bool centerTrack:true
 width: 480
 property real totalPlaybackTime: 0
 property real currentlyPlayingTime: 0
 property string totalPlayTrackNum: qsTr("000074") + viewstyle.empty_string
 property string currentryPlayTrackNum: qsTr("000074") + viewstyle.empty_string
 property string totalPlayTimeOver: qsTr("020021") + viewstyle.empty_string
 property real aPointValue
 property real bPointValue
 property SwipeSelectorViewJudge swipeSelector
 signal reqSwipe()
 QtObject {
  id: p
  property int sliderTopMargin: 5
  property int sliderBackgroudTopMargin: scrubBarSlider.sliderHoldingPressed ? 3 : 4
  property int sliderTouchAreaHeight: 50
  property bool sliderCancel: false
 }
 signal pressed()
 signal released(int time)
 signal playEnded()
 function resetValue() {
  scrubBarSlider.value = currentlyPlayingTime
 }
 function dispTime(time) {
  var min = Math.floor(time / (60 * 1000))
  var sec = Math.floor(time % (60 * 1000) / 1000)
  if (1 === String(min).length) {
   min = ("0" + min)
  }
  sec = ("0" + sec).slice(-2)
  return min + ":" + sec
 }
 function getScrubBarSliderWidth() {
  if (aPointValue && bPointValue) {
   return ((bPointValue - aPointValue) / totalPlaybackTime) * 400
  } else if (!aPointValue && bPointValue) {
   return (bPointValue / totalPlaybackTime) * 400
  } else if (aPointValue && !bPointValue) {
   return ((totalPlaybackTime - aPointValue) / totalPlaybackTime) * 400
  } else {
   return 400
  }
 }
 onCurrentlyPlayingTimeChanged: {
  if (!scrubBarSlider.sliderHoldingPressed) {
   scrubBarSlider.value = currentlyPlayingTime
  } else if (Math.floor(currentlyPlayingTime / 1000) >= Math.floor((bPointValue ? bPointValue : totalPlaybackTime) / 1000)) {
   p.sliderCancel = true
   scrubBarSlider.enabled = false
   scrubBarSlider.enabled = true
   p.sliderCancel = false
   scrubBarSlider.value = currentlyPlayingTime
  }
 }
 SCmnSlider {
  id: scrubBarSlider
  width: getScrubBarSliderWidth()
  height: p.sliderTouchAreaHeight
  x: aPointValue ? 40 + (aPointValue / totalPlaybackTime) * 400 : 40
  y: currentlyPlayingTimeText.height - (p.sliderTouchAreaHeight / 2 - p.sliderTopMargin)
  z: 5
  sliderStep: totalPlaybackTime / 400
  value: base.currentlyPlayingTime
  maxValue: bPointValue ? bPointValue : base.totalPlaybackTime
  minValue: aPointValue ? aPointValue : 0
  tapEnable: true
  pressAndHoldDuration: 50
  expandTapHeightBottom: 10
  expandTapWidth: 40
  onPressed: {
   base.pressed()
  }
  onReleased: {
   if (!p.sliderCancel) {
    base.released(scrubBarSlider.value)
   }
  }
  onValueChanged: {
   if (base.totalPlaybackTime <= scrubBarSlider.value) {
    base.playEnded()
   }
  }
  onStartedSwipe: base.reqSwipe()
  slider_style: SliderStyle {
   groove: Item {
    Image {
     id: grooveImagefg
     width: styleData.handlePosition
     anchors { left: parent.left; verticalCenter: parent.verticalCenter }
     fillMode: Image.Stretch
    }
    Image {
     id: grooveImageTopPosition
     width: sourceSize.width
     height: sourceSize.height
     anchors { left: grooveImagefg.right; leftMargin: -1 * Math.round(width / 2); verticalCenter: parent.verticalCenter }
    }
    states: [
     State {
      name: "not_pressed"
      when: !scrubBarSlider.sliderHoldingPressed
      PropertyChanges { target: grooveImagefg; source: "qrc:/audio_play_track_seek_complete.png" }
      PropertyChanges { target: grooveImageTopPosition; source: "qrc:/btn_audio_play_seekbar_current_point_normal.png" }
     },
     State {
      name: "pressed"
      when: scrubBarSlider.sliderHoldingPressed
      PropertyChanges { target: grooveImagefg; source: "qrc:/audio_play_track_seek_complete_pressed.png" }
      PropertyChanges { target: grooveImageTopPosition; source: "qrc:/btn_audio_play_seekbar_current_point_pressed.png" }
     }
    ]
   }
   handle: Item {}
  }
 }
 onSwipeSelectorChanged: {
  if (swipeSelector) {
   base.swipeSelector.anchors.fill = scrubBarSlider
   base.swipeSelector.target = scrubBarSlider
  }
 }
 Image {
  id: sliderBackground
  width: 400
  x: (base.width - width) / 2
  y: currentlyPlayingTimeText.height + p.sliderBackgroudTopMargin
  z: 2
  states: [
   State {
    name: "not_pressed"
    when: !scrubBarSlider.sliderHoldingPressed
    PropertyChanges { target: sliderBackground; source: "qrc:/audio_play_track_seek_first.png" }
   },
   State {
    name: "pressed"
    when: scrubBarSlider.sliderHoldingPressed
    PropertyChanges { target: sliderBackground; source: "qrc:/audio_play_track_seek_first_pressed.png" }
   }
  ]
 }
 SCmnMonospaceLabel {
  id: currentlyPlayingTimeText
  width: 75
  x: 8
  text: (scrubBarSlider.value >= 1000*60*1000) ? base.totalPlayTimeOver : dispTime(scrubBarSlider.value)
  color: viewstyle.textcolor.L2
  font.weight: Font.Normal
  font.pixelSize: viewstyle.textsize.M
  horizontalAlignment: Text.AlignHCenter
  verticalAlignment: Text.AlignVCenter
 }
 SCmnMonospaceLabel {
  id: totalPlaybackTimeTextArea
  width: 64
  x: slash.x - width
  text: currentryPlayTrackNum
  color: viewstyle.textcolor.L3
  font.weight: Font.Normal
  font.pixelSize: viewstyle.textsize.M
  horizontalAlignment: Text.AlignRight
  verticalAlignment: Text.AlignVCenter
 }
 SCmnMonospaceLabel {
  id: slash
  width: 16
  x: base.centerTrack ? Math.round((base.width - width + (totalPlaybackTimeTextArea.contentWidth || 0) - (totalPlayingTrackNoText.contentWidth || 0)) / 2) : (base.width - width) / 2
  text: qsTr("/")
  color: viewstyle.textcolor.L3
  font.weight: Font.Normal
  font.pixelSize: viewstyle.textsize.M
  horizontalAlignment: Text.AlignHCenter
  verticalAlignment: Text.AlignVCenter
 }
 SCmnMonospaceLabel {
  id: totalPlayingTrackNoText
  width: 64
  x: slash.x + slash.width
  text: totalPlayTrackNum
  color: viewstyle.textcolor.L3
  font.weight: Font.Normal
  font.pixelSize: viewstyle.textsize.M
  horizontalAlignment: Text.AlignLeft
  verticalAlignment: Text.AlignVCenter
 }
 SCmnMonospaceLabel {
  id: totalPlaybackTimeText
  width: 75
  x: 480 - 8 - width
  text: (base.totalPlaybackTime >= 1000*60*1000) ? base.totalPlayTimeOver : dispTime(base.totalPlaybackTime)
  color: viewstyle.textcolor.L2
  font.weight: Font.Normal
  font.pixelSize: viewstyle.textsize.M
  horizontalAlignment: Text.AlignHCenter
  verticalAlignment: Text.AlignVCenter
 }
}
