import QtQuick 2.3
import QtQuick.Controls 1.2
import "qrc:/parts"
import "qrc:/components"
import "qrc:/framework"
import "qrc:/"
Item {
id: syncLyricDisp
visible: true
property int sync_lyric_current_index
property int target_current_index
property var lyric_list
property var navigation_bar
/** type:real ポップアップ枠のY座標 */
property real popup_area_position_y: 74
/** type:real ポップアップ枠の高さ */
property real popup_area_height: 400
/** type:real ポップアップ枠上部と歌詞リスト上部のマージン*/
property real list_top_margin: 6
/** type:real ポップアップ枠下部と歌詞リスト下部のマージン*/
property real list_bottom_margin: 6
/** type:real 歌詞リスト上部とテキストのマージン*/
property real text_top_margin: 8  // レイアウト指示書では12pxとなるが、レイアウト指示書と実装のフォントの差異による描画位置のズレが発生するため、8pxを指定する
signal closeLyricDisp()
signal indexJump(int index)
signal scrolled()
signal backButtonClicked()
signal libraryTopButtonClicked()
signal optionMenuButtonClicked(int index)
QtObject {
id: p
property int line_spacing: 78
property int line_buffer: 3
property real list_left_margin: 10
property real list_right_margin: 10
property real text_left_margin: 20
property real text_right_margin: 20
property int list_animation_duration: 200
property real scroll_indicator_right_margin: 8
property real close_button_top_margin: 6
property real close_button_right_margin: 10
property real close_button_size: 60
property url close_normal_parts: "qrc:/btn_defalut_popup_close_normal.png"
property url close_pressed_parts: "qrc:/btn_defalut_popup_close_pressed.png"
property real popup_area_width: 400
property real no_lyric_text_vertical_offset: 1
property real no_lyric_text_width: 360
property real no_lyric_line_spacing: 36
property real lyrics_initial_position: 0
property string no_lyric: qsTr("020006") + viewstyle.empty_string // "歌詞情報がありません"
property string invalid_lyric: qsTr("020252") + viewstyle.empty_string // "歌詞情報ファイル不正"
property url popup_area_parts: "qrc:/audio_play_popup_area.png"
property url popup_mask_upper: "qrc:/ic_audio_play_popup_mask_upper_40.png"
property url popup_mask_lower: "qrc:/ic_audio_play_popup_mask_lower_40.png"
property int top_index: 0       // 歌詞リストの先頭に表示しているアイテムのインデックス
property int bottom_index: 0    // 歌詞リストの末尾に表示しているアイテムのインデックス
property real item_height: 0.0  // 中央行に表示している歌詞の高さ
property real scroll_to: 0.0    // スクロール先
property bool is_enable_index_jump: false  // インデックスジャンプが有効であるか
property int lyric_disp_line: view.height / line_spacing + 1  // 歌詞の表示行数
property real correction_scroll: (line_spacing * lyric_disp_line - view.height) / 2  // 同期歌詞のスクロール位置の補正値
}
Connections {
target: controller
onUnavailable: {
footer.optionMenuDialog.close()
}
}
/**
* 歌詞なし表示を行う
*/
function lyricDispEmpty()
{
view.visible = false
noLyricDisp.visible = true
nonLyricInfo.text = p.no_lyric
p.is_enable_index_jump = false
syncLyricDisp.target_current_index = syncLyricDisp.sync_lyric_current_index
}
/**
* 歌詞読み込み失敗表示を行う
*/
function lyricDispInvalid()
{
view.visible = false
noLyricDisp.visible = true
nonLyricInfo.text = p.invalid_lyric
p.is_enable_index_jump = false
syncLyricDisp.target_current_index = syncLyricDisp.sync_lyric_current_index
}
/**
* 歌詞の非表示処理を行う
*/
function lyricDispInit()
{
noLyricDisp.visible = false
nonLyricInfo.text = ""
view.visible = false
p.is_enable_index_jump = false
syncLyricDisp.target_current_index = syncLyricDisp.sync_lyric_current_index
}
/**
* 歌詞を先頭位置に表示する
*/
function lyricDispScrollPositionReset()
{
noLyricDisp.visible = false
nonLyricInfo.text = ""
view.visible = true
p.is_enable_index_jump = false
syncLyricDisp.target_current_index = syncLyricDisp.sync_lyric_current_index
anim.running = false
view.positionViewAtBeginning()
}
/**
* 歌詞をスクロールなしで同期箇所を更新する
*/
function lyricDispNotScroll()
{
noLyricDisp.visible = false
nonLyricInfo.text = ""
view.visible = true
syncLyricDisp.target_current_index = syncLyricDisp.sync_lyric_current_index
}
/**
* 歌詞をアニメーションなしでスクロールを行う
*/
function lyricDispScrollAnimationOff()
{
noLyricDisp.visible = false
nonLyricInfo.text = ""
view.visible = true
p.is_enable_index_jump = true
syncLyricDisp.target_current_index = syncLyricDisp.sync_lyric_current_index
anim.running = false
scrollPositionChange()
view.contentY = p.scroll_to
}
/**
* 歌詞のスクロールをアニメーションあり/なしを判定を行い、判定結果に応じたスクロールを行う
*/
function lyricDispScrollAnimationOn()
{
p.top_index = view.indexAt(0, view.contentY)
p.bottom_index = view.indexAt(0, view.contentY + view.height)
if((p.top_index <= syncLyricDisp.sync_lyric_current_index)
&& (p.bottom_index >= syncLyricDisp.sync_lyric_current_index))
{
syncLyricDisp.animationScroll()
}
else
{
syncLyricDisp.lyricDispScrollAnimationOff()
}
}
/**
* 歌詞をアニメーションありでスクロールを行う
*/
function animationScroll()
{
syncLyricDisp.target_current_index = syncLyricDisp.sync_lyric_current_index
anim.running = false
anim.from = view.contentY;
scrollPositionChange()
anim.to = p.scroll_to
anim.running = true
}
/**
* 歌詞のスクロール先を変更する
* 変更したスクロール先はプロパティ：scroll_toに保持する
*/
function scrollPositionChange()
{
view.positionViewAtIndex(syncLyricDisp.target_current_index, ListView.Center)
view.positionViewAtIndex(syncLyricDisp.target_current_index, ListView.Center)
p.item_height = view.itemAt(0, view.contentY + (view.height * 0.5)).children[0].height
p.scroll_to = view.contentY + (p.line_spacing * 0.5) - (p.item_height * 0.5) - p.correction_scroll
}
NumberAnimation { id: anim; target: view; property: "contentY"; duration: p.list_animation_duration }
Item {
id: backGround
anchors.horizontalCenter: parent.horizontalCenter
y: (screenController.y > 0) ? (screenController.y + 8) : syncLyricDisp.popup_area_position_y
width: 400
height: syncLyricDisp.popup_area_height
clip: true
MouseArea {
anchors.fill: parent
}
Rectangle {
id: popupArea
anchors.fill: parent
color: "#80000000" // @LYRIC_MASK_COLOR
}
ListView {
id: view
clip: true
anchors
{
fill: parent;
topMargin: syncLyricDisp.list_top_margin;
leftMargin: p.list_left_margin;
rightMargin: p.list_right_margin;
bottomMargin: syncLyricDisp.list_bottom_margin;
}
model: lyric_list
delegate: delegate
currentIndex: -1
cacheBuffer: height * 2
boundsBehavior: Flickable.StopAtBounds
Image {
id: upperMaskImage
visible: false
opacity: 0
anchors{left: parent.left; top: parent.top}
source: p.popup_mask_upper
}
Image {
id: lowerMaskImage
visible: false
opacity: 0
anchors{left: parent.left; bottom: parent.bottom}
source: p.popup_mask_lower
}
SCmnScrollIndicator {
id: indicator
anchors { top: view.top; bottom: view.bottom;
right: view.right; rightMargin: p.scroll_indicator_right_margin; }
flickable: view
}
Component {
id: delegate
Item {
id: listItem
width: view.width
height: wrapper.height
Rectangle {
id: wrapper
anchors { top: parent.top; left: parent.left; right: parent.right; }
height: "" === model.list_data ? p.line_spacing : contactInfo.lineHeight * contactInfo.lineCount
color: "transparent"
SCmnLabel {
id: contactInfo
anchors
{
top: parent.top;
topMargin: syncLyricDisp.text_top_margin;
left: parent.left;
leftMargin: p.text_left_margin;
right: parent.right;
rightMargin: p.text_right_margin;
}
text: model.list_data
color: (!p.is_enable_index_jump || (index===syncLyricDisp.target_current_index)) ? viewstyle.textcolor.L1 : viewstyle.textcolor.L2
wrapMode: Text.Wrap
font.pixelSize: viewstyle.textsize.M
lineHeightMode: Text.FixedHeight
lineHeight: p.line_spacing
horizontalAlignment: Text.AlignHCenter
verticalAlignment: Text.AlignTop
}
}
MouseArea {
anchors.fill: parent
enabled: p.is_enable_index_jump
onCanceled: syncLyricDisp.scrolled()
onClicked: {
if(!((p.line_buffer > index) || ((view.count - p.line_buffer) <= index))){
syncLyricDisp.indexJump(index)
}
}
}
}
}
}
Rectangle {
id: noLyricDisp
anchors.fill: backGround
color: "transparent"
SCmnLabel {
id: nonLyricInfo
anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter;
verticalCenterOffset: p.no_lyric_text_vertical_offset; }
width: p.no_lyric_text_width
color: viewstyle.textcolor.L2
font.pixelSize: viewstyle.textsize.M
wrapMode: Text.Wrap
horizontalAlignment: Text.AlignHCenter
verticalAlignment: Text.AlignVCenter
lineHeightMode: Text.FixedHeight
lineHeight: p.no_lyric_line_spacing
}
}
SCmnButton {
id: lyricsOff
opacity: 0.78
anchors { top: parent.top; topMargin: p.close_button_top_margin;
right: parent.right; rightMargin: p.close_button_right_margin; }
height: p.close_button_size
width: p.close_button_size
loadComponent: Image {
id: closeBtnPath
anchors { top:parent.top; right: parent.right }
source: p.close_normal_parts
}
pressedComponent: Image {
anchors { top:parent.top; right: parent.right }
source: p.close_pressed_parts
}
onClicked:{
syncLyricDisp.closeLyricDisp()
}
}
}
NavigationBar {
id: footer
anchors { bottom: parent.bottom; left: parent.left; }
properties: syncLyricDisp.navigation_bar
onBack: syncLyricDisp.backButtonClicked()
onLibrary: syncLyricDisp.libraryTopButtonClicked()
onOption: syncLyricDisp.optionMenuButtonClicked(index)
}
}