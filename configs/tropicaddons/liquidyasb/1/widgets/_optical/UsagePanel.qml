import "PrismStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Themes

Item {
    id: view
    property bool systemReducedMotion: false
    readonly property bool reducedMotion: systemReducedMotion || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("PRISM_REDUCED_MOTION") === "1"
    required property Theme theme
    required property string heading
    required property string subheading
    required property real usage
    required property var samples
    required property var metrics
    property bool pinned: false
    signal togglePin()
    signal dragBy(real dx,real dy)
    implicitHeight: content.implicitHeight+32
    implicitWidth: 370
    readonly property real percent: Math.max(0,Math.min(100,Number(usage)||0))
    ColumnLayout {
        id: content
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: parent.top; anchors.margins: 16
        spacing: 8
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                spacing: 8
                Label {
                    id: headingLabel
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    verticalAlignment: Text.AlignVCenter
                    text: view.heading
                    color: view.theme.colors.text
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    MouseArea {
                        anchors.fill: parent; enabled: view.pinned; cursorShape: Qt.SizeAllCursor
                        property point last
                        onPressed: m => last=mapToGlobal(m.x,m.y)
                        onPositionChanged: m => { if(pressed){const p=mapToGlobal(m.x,m.y);view.dragBy(p.x-last.x,p.y-last.y);last=p} }
                    }
                }
                GlassAction { systemReducedMotion: view.reducedMotion;
                    id: pinAction
                    Layout.preferredWidth: 36; Layout.preferredHeight: 36
                    Layout.alignment: Qt.AlignVCenter
                    padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                    opticalKind: "usage-pin"
                    opticalCornerRadius: 18
                    checked: view.pinned
                    textColor: view.theme.colors.text
                    contentItem: Text { text:view.pinned?"\ue77a":"\ue840"; font.family:"Segoe Fluent Icons"; font.pixelSize:16; color:view.theme.colors.text; horizontalAlignment:Text.AlignHCenter; verticalAlignment:Text.AlignVCenter }
                    Accessible.name: view.pinned?Strings.tr("Unpin"):Strings.tr("Pin")
                    ToolTip.visible: hovered
                    ToolTip.text: view.pinned?Strings.tr("Unpin"):Strings.tr("Pin")
                    ToolTip.delay: 500
                    onClicked:view.togglePin()
                }
            }
            Label { Layout.fillWidth: true; text: view.subheading; color: view.theme.colors.textSecondary; font.pixelSize: 12; elide: Text.ElideRight }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 105
            property bool opticalHover: true
            property string opticalKind: "usage-hero"
            property real opticalCornerRadius: radius
            radius: 19
            color: Qt.alpha("#ffffff",0.065)
            border.width:1; border.color:Qt.alpha("#ffffff",0.12)
            RowLayout {
                anchors.fill: parent; anchors.margins: 12
                ColumnLayout {
                    Layout.fillWidth:true; spacing:1
                    Label { text:Strings.tr("CURRENT USAGE"); font.pixelSize:10; font.letterSpacing:1; color:view.theme.colors.textSecondary }
                    Label { text:Math.round(view.percent)+"%"; font.pixelSize:42; font.weight:Font.DemiBold; color:view.theme.colors.text }
                    Label { text:Strings.tr("Live system data"); font.pixelSize:11; color:view.theme.colors.textTertiary }
                }
                Canvas {
                    Layout.preferredWidth:72; Layout.preferredHeight:72
                    property real amount:view.percent
                    Behavior on amount { NumberAnimation { duration: view.reducedMotion ? 0 : 300; easing.type:Easing.OutCubic } }
                    onAmountChanged:requestPaint()
                    onAvailableChanged:if(available)requestPaint()
                    onPaint:{
                        const c=getContext("2d");if(!c)return;c.reset();c.clearRect(0,0,width,height)
                        c.lineWidth=6;c.lineCap="round";c.strokeStyle="rgba(255,255,255,0.12)"
                        const cx=width/2,cy=height/2,r=Math.min(cx,cy)-6
                        c.beginPath();c.arc(cx,cy,r,0,Math.PI*2);c.stroke()
                        if(amount>0){ c.strokeStyle="rgba(240,245,250,0.92)";c.beginPath();c.arc(cx,cy,r,-Math.PI/2,-Math.PI/2+Math.PI*2*amount/100);c.stroke() }
                    }
                }
            }
        }
        Rectangle {
            Layout.fillWidth:true; implicitHeight:126; radius:17
            property bool opticalHover: true
            property string opticalKind: "usage-graph"
            property real opticalCornerRadius: radius
            color:Qt.alpha("#ffffff",0.04); border.width:1; border.color:Qt.alpha("#ffffff",0.085)
            ColumnLayout {
                anchors.fill:parent;anchors.margins:12;spacing:4
                RowLayout {
                    Layout.fillWidth:true
                    Label { text:Strings.tr("Usage history");font.pixelSize:12;font.weight:Font.Medium;color:view.theme.colors.text;Layout.fillWidth:true }
                    Label { text:Strings.tr("%1 samples").arg(view.samples.length);font.pixelSize:10;color:view.theme.colors.textTertiary }
                }
                Canvas {
                    id:plot
                    Layout.fillWidth:true;Layout.fillHeight:true
                    property var values:view.samples
                    onValuesChanged:requestPaint()
                    onWidthChanged:requestPaint()
                    onHeightChanged:requestPaint()
                    onAvailableChanged:if(available)requestPaint()
                    onPaint:{
                        const c=getContext("2d");if(!c||width<4||height<4)return;c.reset();c.clearRect(0,0,width,height)
                        const w=width-28,h=height-8
                        c.font="9px Arial";c.fillStyle="rgba(255,255,255,0.45)"
                        for(let i=0;i<3;i++){const y=4+i*h/2;c.strokeStyle="rgba(255,255,255,0.095)";c.lineWidth=1;c.beginPath();c.moveTo(0,y);c.lineTo(w,y);c.stroke();c.fillText(String(100-i*50),w+5,y+3)}
                        if(!values||values.length<1)return
                        const a=Array.from(values),step=w/59
                        const pts=a.map((v,i)=>({x:w-(a.length-1-i)*step,y:4+h*(1-Math.max(0,Math.min(100,Number(v)||0))/100)}))
                        c.beginPath();c.moveTo(pts[0].x,pts[0].y)
                        for(let i=1;i<pts.length;i++)c.lineTo(pts[i].x,pts[i].y)
                        c.lineTo(pts[pts.length-1].x,4+h);c.lineTo(pts[0].x,4+h);c.closePath()
                        const g=c.createLinearGradient(0,4,0,h+4);g.addColorStop(0,"rgba(233,240,251,0.38)");g.addColorStop(1,"rgba(233,240,251,0.02)");c.fillStyle=g;c.fill()
                        c.beginPath();c.moveTo(pts[0].x,pts[0].y);for(let j=1;j<pts.length;j++)c.lineTo(pts[j].x,pts[j].y)
                        c.strokeStyle="rgba(235,240,248,0.9)";c.lineWidth=1.7;c.lineJoin="round";c.stroke()
                    }
                }
            }
        }
        GridLayout {
            Layout.fillWidth:true;columns:2;columnSpacing:8;rowSpacing:8;uniformCellWidths:true
            Repeater {
                model:view.metrics
                delegate:Rectangle {
                    required property var modelData
                    Layout.fillWidth:true;implicitHeight:Math.max(62,statContent.implicitHeight+24);radius:14
                    property bool opticalHover: true
                    property string opticalKind: "usage-stat"
                    property real opticalCornerRadius: radius
                    color:Qt.alpha("#ffffff",0.045);border.width:1;border.color:Qt.alpha("#ffffff",0.085)
                    ColumnLayout {
                        id: statContent
                        anchors.fill:parent;anchors.margins:12;spacing:4
                        Label { Layout.fillWidth:true;text:modelData[0];color:view.theme.colors.textSecondary;font.pixelSize:11;elide:Text.ElideRight }
                        Label { Layout.fillWidth:true;text:modelData[1];color:view.theme.colors.text;font.pixelSize:20;font.weight:Font.DemiBold;elide:Text.ElideRight }
                    }
                }
            }
        }
    }
}