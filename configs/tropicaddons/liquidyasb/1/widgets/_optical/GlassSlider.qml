import QtQuick
import Yasb
import QtQuick.Controls.Basic as Basic

// Native Qt Quick Slider with a fixed handle hit geometry. Only the small
// painted capsule morphs; value/position, keyboard and pointer input stay native.
Basic.Slider {
    id: slider
    property color accent: "#eeeeee"
    property bool darkSurface: true
    property color railInk: darkSurface ? Qt.rgba(1,1,1,0.20) : Qt.rgba(0,0,0,0.23)
    property color fillInk: Qt.alpha(accent, 0.90)
    readonly property bool opticalSlider: true
    property bool systemReducedMotion: false
    readonly property bool reducedMotion: systemReducedMotion || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("PRISM_REDUCED_MOTION") === "1"
    // A fixed carrier gives identical native pointer mapping at either end.
    readonly property real carrierWidth: 28
    readonly property real carrierHeight: 18
    readonly property real railLength: Math.max(0, availableWidth - carrierWidth)
    readonly property real railStart: leftPadding + carrierWidth/2
    readonly property real visualAmount: Math.max(0,Math.min(1,visualPosition))
    readonly property real fillLength: railLength * (mirrored ? 1-visualAmount : visualAmount)
    readonly property real fillStart: mirrored ? railLength-fillLength : 0
    padding: 0
    implicitHeight: 32
    implicitWidth: 84
    hoverEnabled: true

    background: Rectangle {
        x: slider.railStart
        y: slider.topPadding + slider.availableHeight/2-height/2
        width: slider.railLength
        height: 6
        radius: 3
        color: slider.railInk
        opacity: slider.enabled ? 1 : 0.42
        Rectangle {
            x: slider.fillStart
            width: slider.fillLength; height: parent.height
            radius: 3; color: slider.fillInk
        }
    }
    handle: Item {
        id: carrier
        // These dimensions are consumed by Qt's Slider pointer mapping;
        // they never animate, including at 0 and 100 or in RTL.
        width: slider.carrierWidth; height: slider.carrierHeight
        implicitWidth: slider.carrierWidth; implicitHeight: slider.carrierHeight
        x: slider.leftPadding + slider.visualAmount*slider.railLength
        y: slider.topPadding + slider.availableHeight/2-height/2
        Accessible.ignored: true
        opacity: slider.enabled ? 1 : 0.5
        Canvas {
            id: lens
            anchors.centerIn: parent
            property real morph: slider.pressed ? 1 : 0
            Behavior on morph {
                enabled: !slider.reducedMotion
                NumberAnimation { duration: slider.pressed ? 92 : 145; easing.type: Easing.OutCubic }
            }
            width: 20 + 8*morph
            height: 14 + 4*morph
            antialiasing: true
            // Local optical sampling, not an image of the screen. Rail bounds and
            // the fill endpoint are the same values as the actual background.
            readonly property real railLeft: -slider.visualAmount*slider.railLength
            readonly property real railRight: (1-slider.visualAmount)*slider.railLength
            readonly property real fillLeft: railLeft + slider.fillStart
            readonly property real fillRight: fillLeft + slider.fillLength
            readonly property color ink: slider.fillInk
            readonly property color baseInk: slider.railInk
            readonly property bool focusRing: slider.visualFocus
            readonly property bool dark: slider.darkSurface
            readonly property bool hover: slider.hovered
            onRailLeftChanged: requestPaint()
            onRailRightChanged: requestPaint()
            onFillLeftChanged: requestPaint()
            onFillRightChanged: requestPaint()
            onInkChanged: requestPaint()
            onBaseInkChanged: requestPaint()
            onFocusRingChanged: requestPaint()
            onDarkChanged: requestPaint()
            onHoverChanged: requestPaint()
            onMorphChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onAvailableChanged: if (available) requestPaint()
            onPaint: {
                const c=getContext("2d")
                if(!c || width<2 || height<2)return
                c.reset(); c.clearRect(0,0,width,height)
                const w=width,h=height,cx=w/2,cy=h/2,t=morph
                function outline(inset) {
                    c.beginPath()
                    const r=Math.max(0,(h-2*inset)/2)
                    c.roundedRect(inset,inset,w-2*inset,h-2*inset,r,r)
                }
                // Soft dark perimeter separates the filled rail from the
                // neutral resting capsule even on a bright wallpaper.
                outline(0.7)
                c.lineWidth=1.25; c.strokeStyle="rgba(0,0,0,0.52)"; c.stroke()
                c.save(); outline(1.15); c.clip()
                const body=c.createLinearGradient(0,0,0,h)
                body.addColorStop(0,"rgba(255,255,255,"+(dark ? 0.33-0.19*t : 0.20-0.11*t)+")")
                body.addColorStop(0.45,"rgba(255,255,255,"+(0.085-0.055*t)+")")
                body.addColorStop(1,"rgba(0,0,0,"+(dark ? 0.22-0.11*t : 0.11-0.05*t)+")")
                c.fillStyle=body; c.fillRect(0,0,w,h)
                // Press enlarges the real local rail beneath the lens. Fill
                // remains attached to the exact carrier centre, with RTL's
                // empty and filled sides reversed. Track edges stay clipped.
                const mag=1+0.22*t, rh=6+3.8*t
                const left=cx+railLeft*mag,right=cx+railRight*mag
                // Three local, concentric samples feather just the enlarged
                // rail inside the lens by up to 1.05 px. The true fill edge
                // stays at the carrier centre; nothing outside this clip
                // is softened or resampled.
                const feather=1.05*t
                function paintSample(a,b,colour,strength,spread,weight) {
                    if(b<=a || weight<=0) return
                    const sampleHeight=rh+2*spread
                    const sampleWidth=b-a+2*spread
                    const sampleRadius=Math.min(sampleHeight/2,sampleWidth/2)
                    c.beginPath()
                    c.roundedRect(a-spread,cy-sampleHeight/2,sampleWidth,sampleHeight,sampleRadius,sampleRadius)
                    c.globalAlpha=strength*weight
                    c.fillStyle=colour; c.fill(); c.globalAlpha=1
                }
                function paintFrostedRail(a,b,colour,strength) {
                    paintSample(a,b,colour,strength,feather,0.12*t)
                    paintSample(a,b,colour,strength,feather*0.52,0.19*t)
                    paintSample(a,b,colour,strength,0,1-0.20*t)
                }
                if(right>left) {
                    paintFrostedRail(left,right,baseInk,1)
                    const fLeft=cx+fillLeft*mag,fRight=cx+fillRight*mag
                    if(fRight>fLeft)
                        paintFrostedRail(fLeft,fRight,ink,0.58+0.31*t)
                }
                // Frosted pearl at rest becomes a translucent, softly frosted lens on
                // press. The sampled rail is genuinely revealed, not merely
                // hidden behind a larger opaque thumb.
                const veil=c.createLinearGradient(0,0,0,h)
                veil.addColorStop(0,"rgba("+(dark?"232,232,232":"225,225,225")+","+(0.84-0.62*t)+")")
                veil.addColorStop(0.48,"rgba("+(dark?"218,218,218":"205,205,205")+","+(0.80-0.60*t)+")")
                veil.addColorStop(1,"rgba("+(dark?"198,198,198":"188,188,188")+","+(0.78-0.60*t)+")")
                c.fillStyle=veil; c.fillRect(0,0,w,h)
                const sheen=c.createLinearGradient(0,1,0,h-1)
                sheen.addColorStop(0,"rgba(255,255,255,"+(0.13+0.08*t)+")")
                sheen.addColorStop(0.42,"rgba(255,255,255,0.015)")
                sheen.addColorStop(1,"rgba(0,0,0,0.02)")
                c.fillStyle=sheen; c.fillRect(0,0,w,h)
                c.restore()
                outline(1.2)
                c.lineWidth=0.9; c.strokeStyle="rgba(255,255,255,"+(0.27+0.17*t+(hover?0.08:0))+")"; c.stroke()
                // Two short opposed caustic rims; no solid white knob.
                c.lineCap="round"; c.lineWidth=1.0+0.25*t
                c.strokeStyle="rgba(255,255,255,"+(0.65+0.19*t)+")"
                c.beginPath(); c.moveTo(2.8,cy-1)
                c.quadraticCurveTo(3.5,2.1,8.0,1.8);c.lineTo(w*0.56,1.8);c.stroke()
                c.strokeStyle="rgba(255,255,255,"+(0.35+0.32*t)+")"
                c.beginPath(); c.moveTo(w-2.8,cy+1)
                c.quadraticCurveTo(w-3.7,h-2,w-8,h-1.8);c.lineTo(w*0.47,h-1.8);c.stroke()
                if(focusRing) {
                    outline(0.8); c.lineWidth=1.6
                    c.strokeStyle=dark ? "#ffffff" : "#111111"; c.stroke()
                }
            }
        }
    }
}
