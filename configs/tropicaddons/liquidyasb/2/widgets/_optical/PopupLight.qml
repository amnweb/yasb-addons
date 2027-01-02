import QtQuick
import Yasb
import QtQuick.Templates as T

// Lightweight, pointer-driven specular light. Does not grab clicks.
Item {
    id: glowLayer
    anchors.fill: parent
    z: 100
    property bool direct: false
    property real cornerRadius: 14
    property Item hoveredControl: null
    property Item sliderOwner: null
    // Something is carried over the panel: the light would stay where it was taken
    property bool carrying: false
    readonly property bool draggingSlider: carrying || sliderOwner?.pressed === true
    Connections {
        target: glowLayer.sliderOwner
        function onPressedChanged() { glowLayer.updateTarget(false) }
    }
    property Item previousOwner: null
    property Item pressOwner: null
    property point pressStart: Qt.point(0,0)
    property point pressLast: Qt.point(0,0)
    readonly property bool pressOwnerValid: pressOwner!==null && pressOwner.visible && pressOwner.enabled
    function validatePressOwner() {
        if(!pressOwnerValid && (pressHeld || Math.abs(pressPhase)>0.001))cancelPressVisual()
    }
    // Owner deactivation can occur in a control's own enabled binding.
    // Defer cancellation to avoid a reentrant pressOwnerValid binding loop.
    onPressOwnerValidChanged: Qt.callLater(glowLayer.validatePressOwner)
    onVisibleChanged: if(!visible && (pressOwner || pressHeld))cancelPressVisual()
    readonly property rect paintedLens: pressOwner ? pressLensRect(movingLens,pressPhase,pressBoundsFor(pressOwner)) : movingLens
    // A decorative, owner-captured gel press. No item, label or hit target scales.
    function pressLensRect(base,phase,limit) {
        phase=Math.max(-1,Math.min(1,phase))
        if(Math.abs(phase)<0.0001 || base.width<2 || base.height<2) return base
        const squeeze=Math.min(4,Math.max(2,base.height*0.11))
        const spread=Math.min(3,Math.max(2,base.width*0.06))
        const pop=Math.min(2,Math.max(1.5,base.height*0.075))
        const dw=phase>=0 ? phase*spread : phase*1.1
        const dh=phase>=0 ? -phase*squeeze : -phase*pop
        const x=Math.max(limit.x,base.x-dw/2)
        const y=Math.max(limit.y,base.y-dh/2)
        const right=Math.min(limit.x+limit.width,base.x+base.width+dw/2)
        const bottom=Math.min(limit.y+limit.height,base.y+base.height+dh/2)
        return Qt.rect(x,y,Math.max(0,right-x),Math.max(0,bottom-y))
    }
    property bool pressHeld: false
    property real pressPhase: 0
    readonly property real pressEnergy: Math.max(pressHeld ? 0.72 : 0, Math.abs(pressPhase))
    Move {
        id: pressSqueeze
        target: glowLayer; name: "pressPhase"; to: 1
        duration: 70; curve: Easing.OutCubic
    }
    SequentialAnimation {
        id: pressRebound
        Move { inner: true; target: glowLayer; name: "pressPhase"; to: -1; duration: 75; curve: Easing.OutCubic }
        Move { inner: true; target: glowLayer; name: "pressPhase"; to: 0; duration: 125; curve: Easing.OutCubic }
        onStopped: Motion.halt(glowLayer, "pressPhase")
        onFinished: if (!pressHeld) pressOwner=null
    }
    function beginPressVisual() {
        pressSqueeze.stop(); pressRebound.stop()
        pressHeld=true
        if(reducedMotion) pressPhase=0
        else {
            // Rapid re-press begins from the currently rendered shape.
            pressSqueeze.start()
        }
    }
    function endPressVisual() {
        if(!pressHeld)return
        pressHeld=false
        pressSqueeze.stop(); pressRebound.stop()
        if(reducedMotion) {pressPhase=0;pressOwner=null}
        else pressRebound.start()
    }
    function cancelPressVisual() {
        pressSqueeze.stop();pressRebound.stop()
        pressHeld=false;pressPhase=0;pressOwner=null
    }
    function movedBeyondPress(start,point) {
        return Math.hypot(start.x-point.x,start.y-point.y)>10
    }

    function pressBoundsFor(control) {
        let x=1,y=1,right=width-1,bottom=height-1
        for(let p=control.parent;p && p!==glowLayer.parent;p=p.parent) {
            if(!p.clip)continue
            const a=p.mapToItem(glowLayer,0,0), b=p.mapToItem(glowLayer,p.width,p.height)
            x=Math.max(x,a.x);y=Math.max(y,a.y)
            right=Math.min(right,b.x);bottom=Math.min(bottom,b.y)
        }
        return Qt.rect(x,y,Math.max(0,right-x),Math.max(0,bottom-y))
    }
    // Determine a real click recipient underneath a passive optical card.
    // Exclude sliders, text inputs, drag-only areas and disabled items.
    function nativeClickAt(item,p) {
        if(!item || item===glowLayer || !item.visible || !item.enabled || item.opacity<0.04)return false
        const inside=item.contains(item.mapFromItem(glowLayer,p.x,p.y))
        if(item.clip && !inside)return false
        if(item.opticalSlider===true || (item as T.Slider) || (item as T.TextField))return false
        for(let i=item.children.length-1;i>=0;i--)
            if(nativeClickAt(item.children[i],p))return true
        if(!inside)return false
        if(item as T.AbstractButton)return true
        const area=item as MouseArea
        if(area && (area.acceptedButtons & Qt.LeftButton) && area.cursorShape!==Qt.SizeAllCursor && !area.drag.target)return true
        for(const obj of item.data)
            if(obj instanceof TapHandler && obj.enabled && (obj.acceptedButtons & Qt.LeftButton))return true
        return false
    }
    function clickOwnerAt(p) {
        if(!visible || draggingSlider)return null
        const owner=direct ? glowLayer : targetAt(glowLayer.parent,p)
        if(!owner || owner.opticalSlider===true || (owner as T.Slider) || (owner as T.TextField))return null
        if(owner!==glowLayer) return nativeClickAt(owner,p)?owner:null
        if(!glowLayer.contains(p))return null
        // Direct decorative layers (e.g. power disc or wallpaper thumbnail)
        // may sit inside a native button or an existing TapHandler.
        if(nativeClickAt(glowLayer.parent,p))return owner
        for(let n=glowLayer.parent;n;n=n.parent) {
            if(n as T.AbstractButton)return n.enabled ? owner : null
            if(n.clip)break
        }
        return null
    }
    function beginPopupPress(p) {
        const owner=clickOwnerAt(p)
        if(!owner){cancelPressVisual();return}
        if(pressOwner && pressOwner!==owner)cancelPressVisual()
        pressOwner=owner;pressStart=p;pressLast=p
        const rect=rectFor(owner)
        if(rect.width<2 || rect.height<2){cancelPressVisual();return}
        lensTravel.stop();lensFrom=rect;lensTo=rect;lensProgress=1
        beginPressVisual()
    }
    function maintainPopupPress(p,ending) {
        if(!pressOwner)return
        if(!pressOwnerValid || clickOwnerAt(p)!==pressOwner || movedBeyondPress(pressStart,p)) {
            cancelPressVisual();return
        }
        pressLast=p
        if(ending)endPressVisual()
    }
    PointHandler {
        id: popupPressPointer
        parent: glowLayer
        target: null
        acceptedButtons: Qt.LeftButton
        onActiveChanged: if(active) glowLayer.beginPopupPress(point.position); else glowLayer.maintainPopupPress(glowLayer.pressLast,true)
        onPointChanged: if(active && glowLayer.pressHeld && (point.pressedButtons & Qt.LeftButton)) glowLayer.maintainPopupPress(point.position,false)
        onCanceled: glowLayer.cancelPressVisual()
    }

    property string lastViewport: ""
    function viewportFor(control) {
        if (!control) return ""
        const chain=[]
        for(let p=control.parent;p;p=p.parent){
            chain.push(p.x,p.y,p.width,p.height,p.scale,p.rotation,p.visible,p.enabled,p.opacity)
            if(p===glowLayer.parent)break
        }
        return chain.join(",")
    }
    property bool systemReducedMotion: false
    readonly property bool reducedMotion: systemReducedMotion || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    // Adjacent controls share a lens, not a second click target. Geometry is
    // evaluated in local logical pixels; distant controls must never sweep.
    function sameLensRect(a,b) {
        return Math.abs(a.x-b.x)<0.05 && Math.abs(a.y-b.y)<0.05
            && Math.abs(a.width-b.width)<0.05 && Math.abs(a.height-b.height)<0.05
    }
    function adjacentLens(a,b) {
        if (a.width<2 || a.height<2 || b.width<2 || b.height<2) return false
        // Between two large cards the travelling light looks like a card that is out of place, so there it just appears
        if (Math.min(a.height,b.height)>60 && Math.min(a.width,b.width)>60) return false
        const dx=Math.abs(a.x+a.width/2-b.x-b.width/2)
        const dy=Math.abs(a.y+a.height/2-b.y-b.height/2)
        const ox=Math.min(a.x+a.width,b.x+b.width)-Math.max(a.x,b.x)
        const oy=Math.min(a.y+a.height,b.y+b.height)-Math.max(a.y,b.y)
        // Edge gap and proportional cross-overlap, not a fixed centre cutoff:
        // the Control Center's two ~161 px tiles are legitimate neighbours.
        const maxX=Math.min(260,(a.width+b.width)*0.5+16)
        const maxY=Math.min(260,(a.height+b.height)*0.5+16)
        return (dx>0.5 && dx<=maxX && ox>=-14 && oy>=Math.min(a.height,b.height)*0.72)
            || (dy>0.5 && dy<=maxY && oy>=-14 && ox>=Math.min(a.width,b.width)*0.72)
    }
    function lensBetween(a,b,t) {
        t=Math.max(0,Math.min(1,t))
        const u=t*(0.25+t*(2.25-1.5*t))
        const cx=a.x+(b.x-a.x)*u, cy=a.y+(b.y-a.y)*u
        const w=a.width+(b.width-a.width)*u, h=a.height+(b.height-a.height)*u
        const dx=b.x+b.width/2-a.x-a.width/2, dy=b.y+b.height/2-a.y-a.height/2
        const maxPull=Math.min(7,Math.max(4,Math.min(a.height,b.height)*0.085))
        const pull=Math.min(maxPull,Math.hypot(dx,dy)*0.15)*Math.sin(Math.PI*t)
        // Stretch along the direction of travel; strictly bounded by the
        // union of the departing and arriving controls, without overshoot.
        const x=Math.max(Math.min(a.x,b.x),cx+(Math.abs(dx)>=Math.abs(dy)&&dx<0?-pull:0))
        const y=Math.max(Math.min(a.y,b.y),cy+(Math.abs(dy)>Math.abs(dx)&&dy<0?-pull:0))
        const right=Math.min(Math.max(a.x+a.width,b.x+b.width),cx+w+(Math.abs(dx)>=Math.abs(dy)&&dx>0?pull:0))
        const bottom=Math.min(Math.max(a.y+a.height,b.y+b.height),cy+h+(Math.abs(dy)>Math.abs(dx)&&dy>0?pull:0))
        return Qt.rect(x,y,Math.max(0,right-x),Math.max(0,bottom-y))
    }
    function nearLens(rect,p) {
        if(rect.width<2 || rect.height<2) return false
        const dx=Math.max(rect.x-p.x,0,p.x-rect.x-rect.width)
        const dy=Math.max(rect.y-p.y,0,p.y-rect.y-rect.height)
        return Math.hypot(dx,dy)<=14
    }
    function minorRetarget(a,b) {
        return Math.max(Math.abs(a.x-b.x),Math.abs(a.y-b.y),
            Math.abs(a.width-b.width),Math.abs(a.height-b.height))<=4
    }
    property bool gapHeld: false
    readonly property real lensEnergy: reducedMotion ? 0 : Math.sin(Math.PI*lensProgress)
    property rect lensFrom: Qt.rect(0,0,0,0)
    property rect lensTo: Qt.rect(0,0,0,0)
    property real lensProgress: 1
    readonly property rect movingLens: lensBetween(lensFrom,lensTo,lensProgress)
    Move {
        id: lensTravel
        target: glowLayer
        name: "lensProgress"
        from: 0; to: 1; duration: 215
        // Geometry easing is calculated once in lensBetween.
        curve: Easing.Linear
    }
    function placeLens(rect, glide, followMinor) {
        if (sameLensRect(lensTo,rect)) return
        if (followMinor && lensTravel.running && minorRetarget(lensTo,rect)) {
            // A hovered tile animates its own scale; do not interrupt the
            // lens on every geometry notification from that animation.
            lensTo=rect
            return
        }
        const start=movingLens
        const old=lensTo
        lensTravel.stop()
        if (glide && adjacentLens(old,rect) &&
                (adjacentLens(start,rect) || minorRetarget(start,rect))) {
            lensFrom=start; lensTo=rect; lensProgress=0
            lensTravel.start()
        } else {
            lensFrom=rect; lensTo=rect; lensProgress=1
        }
    }
    onReducedMotionChanged: if (reducedMotion) {
        lensTravel.stop(); lensFrom=lensTo; lensProgress=1
        clearHoverGap()
        cancelPressVisual()
    }

    property real activeRadius: cornerRadius
    property bool brightSurface: false
    property bool bottomOnly: false

    // Passive visual cards explicitly opt in; actual buttons and sliders
    // remain hoverable without attaching an extra click area.
    function targetAt(item,p) {
        if (!item || item === glowLayer || !item.visible || !item.enabled || item.opacity < 0.04) return null
        const local=item.mapFromItem(glowLayer,p.x,p.y)
        const inside=item.contains(local)
        if (item.clip && !inside) return null
        if (inside && item.opticalSlider === true) return item
        for(let i=item.children.length-1;i>=0;i--){
            const hit=targetAt(item.children[i],p)
            if(hit)return hit
        }
        if(!inside || item.width<12 || item.height<12)return null
        if(item.opticalOwner) return item.opticalOwner
        if(item.opticalHover === true)return item
        if(item.width>glowLayer.width*0.95 && item.height>glowLayer.height*0.85)return null
        if((item as T.AbstractButton) || (item as T.Slider) || (item as T.TextField))return item
        const area=item as MouseArea
        if(area && area.acceptedButtons!==Qt.NoButton && area.cursorShape!==Qt.SizeAllCursor)return item
        // Run this as a function handling events, never in a binding to
        // Item.data (that non-notifying list flooded the previous log).
        for(const obj of item.data){
            if(obj instanceof TapHandler && obj.enabled)return item
        }
        return null
    }
    function rectFor(control) {
        if(control===glowLayer)return Qt.rect(1,1,width-2,height-2)
        const ix=Math.max(0,Number(control.opticalInsetX)||0)
        const iy=Math.max(0,Number(control.opticalInsetY)||0)
        const a=control.mapToItem(glowLayer,ix,iy)
        const b=control.mapToItem(glowLayer,control.width-ix,control.height-iy)
        let x=Math.max(1,a.x),y=Math.max(1,a.y)
        let right=Math.min(width-1,b.x),bottom=Math.min(height-1,b.y)
        // Scrolled/cropped delegates must not paint outside their viewport.
        for(let p=control.parent;p && p!==glowLayer.parent;p=p.parent){
            if(!p.clip)continue
            const ca=p.mapToItem(glowLayer,0,0),cb=p.mapToItem(glowLayer,p.width,p.height)
            x=Math.max(x,ca.x);y=Math.max(y,ca.y)
            right=Math.min(right,cb.x);bottom=Math.min(bottom,cb.y)
        }
        return Qt.rect(x,y,Math.max(0,right-x),Math.max(0,bottom-y))
    }
    function clearHoverGap() {
        gapBridge.stop();gapHeld=false;previousOwner=null
    }
    function loseTarget(allowGlide) {
        hoveredControl=null
        if(pressOwner)cancelPressVisual()
        if (!reducedMotion && !direct && visible && pointer.hovered &&
                previousOwner && nearLens(lensTo,pointer.point.position)) {
            if (gapHeld) return
            if (allowGlide) {gapHeld=true;gapBridge.start();return}
        }
        clearHoverGap()
    }
    Timer {
        id: gapBridge
        interval: 65; repeat: false
        onTriggered: glowLayer.clearHoverGap()
    }
    function updateTarget(allowGlide){
        if (draggingSlider) { loseTarget(false); return }
        if(!pointer.hovered || !visible){sliderOwner=null;loseTarget(false);return}
        const control=direct ? glowLayer : targetAt(glowLayer.parent,pointer.point.position)
        if(!control){sliderOwner=null; loseTarget(allowGlide);return}
        if(pressOwner && pressOwner!==control)cancelPressVisual()
        sliderOwner=control.opticalSlider === true ? control : null
        if(draggingSlider){loseTarget(false);return}
        const r=rectFor(control)
        if(r.width<2 || r.height<2){loseTarget(allowGlide);return}
        const radius=control.opticalCornerRadius === undefined ? cornerRadius : Math.max(0, Number(control.opticalCornerRadius))
        const bottom=control.opticalBottomOnly===true
        const bright=control.opticalBright===true
        // Only sibling controls of compatible shapes can share travel.
        // Geometry probes (scroll, resize, overlapping panels) snap instead.
        const same=previousOwner===control
        const glide=allowGlide && !reducedMotion && !direct && (gapHeld || light.opacity>0.2)
            && previousOwner && !same && previousOwner.parent===control.parent
            && bottomOnly===bottom && brightSurface===bright && Math.abs(activeRadius-radius)<4
        gapBridge.stop();gapHeld=false
        activeRadius=radius; bottomOnly=bottom; brightSurface=bright
        placeLens(r,glide,same && lastViewport===viewportFor(control))
        lastViewport=viewportFor(control)
        previousOwner=control
        hoveredControl=control
    }
    // The panel's own rim, on the layers that lie over a whole panel
    Loader {
        anchors.fill: parent
        active: !glowLayer.direct && (Edge.light || Edge.strip) && glowLayer.parent?.radius !== undefined
        sourceComponent: EdgeRim { surface: glowLayer.parent }
    }
    // Light falls on a panel from above. It is part of the panel's own fill, so nothing written there grows pale.
    readonly property color ground: !direct && parent?.color !== undefined ? parent.color : "#00000000"
    function lit(c, share) {
        const all = share + c.a*(1 - share), part = all > 0 ? share/all : 0
        return Qt.rgba(c.r + (0.90 - c.r)*part, c.g + (0.93 - c.g)*part, c.b + (1 - c.b)*part, all)
    }
    Gradient {
        id: fromAbove
        GradientStop { position: 0; color: glowLayer.lit(glowLayer.ground, 0.085) }
        GradientStop { position: 0.15; color: glowLayer.lit(glowLayer.ground, 0.016) }
        GradientStop { position: 0.4; color: glowLayer.ground }
    }
    Binding {
        target: glowLayer.parent; property: "gradient"; value: fromAbove
        when: !glowLayer.direct && Edge.light && glowLayer.parent?.radius !== undefined
    }
    // And its shadow, in the room the window has around it
    Loader {
        id: fall
        readonly property var room: glowLayer.Window.window
        anchors.fill: parent
        active: !glowLayer.direct && Edge.light && glowLayer.parent?.radius !== undefined && GraphicsInfo.api !== GraphicsInfo.Software
        sourceComponent: Item {
            Shadow {
                // How far the window reaches past the panel. Read again whenever one of them moves or grows.
                readonly property rect space: {
                    const panel = glowLayer.parent, watched = [panel.scale, panel.width, panel.height, fall.room?.width, fall.room?.height]
                    if (!fall.room) return Qt.rect(0, 0, 0, 0)
                    const from = glowLayer.mapFromItem(null, 0, 0), to = glowLayer.mapFromItem(null, fall.room.width, fall.room.height)
                    const left = Math.max(-40, from.x), top = Math.max(-40, from.y)
                    return Qt.rect(left, top, Math.min(glowLayer.width + 40, to.x) - left, Math.min(glowLayer.height + 40, to.y) - top)
                }
                x: space.x; y: space.y
                width: space.width; height: space.height
                body: Qt.rect(-x, -y, glowLayer.width, glowLayer.height)
                radius: glowLayer.parent.radius
                ends: Qt.point(space.y > -24 ? 14 : 0, space.y + space.height < glowLayer.height + 36 ? 14 : 0)
            }
        }
    }
    HoverHandler {
        id:pointer
        // On the panel itself. On this layer, which lies over everything, it kept the pointer from every button below.
        parent:glowLayer.direct?glowLayer:glowLayer.parent
        target:null
        blocking:false
        onHoveredChanged: glowLayer.updateTarget(true)
        onPointChanged: glowLayer.updateTarget(true)
    }
    // The actual pointer moves immediately. Under a stationary pointer, watch
    // just the acquired owner's geometry/ancestors (including Flickable.contentItem)
    // rather than walking the popup tree eleven times a second. A slow safety
    // probe also catches a new overlapping sibling with no pointer or layout event.
    readonly property string trackedGeometry: {
        if (!pointer.hovered || !visible || !hoveredControl) return ""
        const chain=[]
        for(let p=hoveredControl; p; p=p.parent){
            chain.push(p.x,p.y,p.width,p.height,p.scale,p.rotation,p.visible,p.enabled,p.opacity)
            if(p===glowLayer.parent)break
        }
        return chain.join(",")
    }
    onTrackedGeometryChanged: if(pointer.hovered) Qt.callLater(glowLayer.updateTarget, false)
    Timer {
        interval: 700
        repeat: true
        running: pointer.hovered && glowLayer.visible && !glowLayer.direct
        onTriggered: glowLayer.updateTarget(false)
    }
    Canvas {
        id: light
        x: glowLayer.paintedLens.x; y: glowLayer.paintedLens.y
        width: glowLayer.paintedLens.width; height: glowLayer.paintedLens.height
        opacity: glowGlide.value
        Glide { id: glowGlide; goal: glowLayer.hoveredControl ? 1 : glowLayer.gapHeld ? 0.68 : 0; duration: glowLayer.reducedMotion ? 0 : 105; curve: Easing.OutCubic }
        visible: !glowLayer.draggingSlider && opacity>0.001 && width>0 && height>0
        antialiasing: true
        // The light trails the pointer. A Behavior would keep the whole window rendering at the
        // display's rate (200 Hz here) for as long as the pointer moves, so ease it in 16 ms steps.
        readonly property real targetX: !(glowLayer.reducedMotion) && (glowLayer.hoveredControl || glowLayer.gapHeld)?Math.max(0,Math.min(width,pointer.point.position.x-x)):width/2
        readonly property real targetY: !(glowLayer.reducedMotion) && (glowLayer.hoveredControl || glowLayer.gapHeld)?Math.max(0,Math.min(height,pointer.point.position.y-y)):height/2
        property real lightX: 0
        property real lightY: 0
        // How far the light trails, taken per step so pointer events alone never repaint
        property real lightLag: 0
        function followLight() {
            if (!visible || glowLayer.reducedMotion) { lightPacer.stop(); lightX = targetX; lightY = targetY; lightLag = 0 }
            else if (!lightPacer.running) lightPacer.start()
        }
        onTargetXChanged: followLight()
        onTargetYChanged: followLight()
        Pacer {
            id: lightPacer
            onBeat: {
                const dx = light.targetX-light.lightX, dy = light.targetY-light.lightY
                const done = Math.abs(dx) < 0.25 && Math.abs(dy) < 0.25
                light.lightX = done ? light.targetX : light.lightX+dx*0.32
                light.lightY = done ? light.targetY : light.lightY+dy*0.32
                light.lightLag = Math.hypot(light.targetX-light.lightX,light.targetY-light.lightY)
                if (done) stop()
            }
        }
        readonly property real fluidEnergy: glowLayer.reducedMotion || !(glowLayer.hoveredControl || glowLayer.gapHeld) ? 0 :
            Math.max(glowLayer.lensEnergy,Math.min(0.72,lightLag/22))
        readonly property real pressEnergy: glowLayer.pressEnergy
        onPressEnergyChanged: if(visible) requestPaint()
        onFluidEnergyChanged: if(visible) requestPaint()
        onLightXChanged: if(visible) requestPaint()
        onLightYChanged: if(visible) requestPaint()
        onXChanged: if(visible) requestPaint()
        onYChanged: if(visible) requestPaint()
        onWidthChanged: if(visible) requestPaint()
        onHeightChanged: if(visible) requestPaint()
        onVisibleChanged: if(visible) requestPaint()
        onAvailableChanged: if(available&&visible) requestPaint()
        Connections {
            target: glowLayer
            function onBottomOnlyChanged() { if(light.visible) light.requestPaint() }
            function onActiveRadiusChanged() { if(light.visible) light.requestPaint() }
            function onBrightSurfaceChanged() { if(light.visible) light.requestPaint() }
        }
        onPaint: {
            const c=getContext("2d")
            if(!c||width<2||height<2)return
            c.reset();c.clearRect(0,0,width,height)
            const w=width,h=height,r=Math.min(glowLayer.activeRadius,h/2-0.6,w/2-0.6)
            const px=lightX,py=lightY
            function outline(inset) {
                const l=inset,t=inset,b=h-inset,right=w-inset
                c.beginPath()
                if (!glowLayer.bottomOnly) { c.roundedRect(l,t,w-2*inset,h-2*inset,r,r); return }
                c.moveTo(l,t); c.lineTo(right,t); c.lineTo(right,b-r)
                c.quadraticCurveTo(right,b,right-r,b); c.lineTo(l+r,b)
                c.quadraticCurveTo(l,b,l,b-r); c.lineTo(l,t); c.closePath()
            }
            c.save();outline(0.6);c.clip()
            const shine=c.createRadialGradient(px,py-3,0,px,py-3,Math.max(24,Math.min(115,w*0.7)))
            shine.addColorStop(0,glowLayer.brightSurface?"rgba(12,12,12,"+(0.13+0.045*fluidEnergy+0.035*pressEnergy)+")":"rgba(255,255,255,"+(0.20+0.065*fluidEnergy+0.04*pressEnergy)+")")
            shine.addColorStop(0.4,glowLayer.brightSurface?"rgba(12,12,12,0.055)":"rgba(255,255,255,0.07)")
            shine.addColorStop(1,"rgba(255,255,255,0.006)")
            c.fillStyle=shine;c.fillRect(0,0,w,h);c.restore()
            outline(0.7)
            const rim=c.createRadialGradient(px,py-5,0,px,py-5,Math.max(25,Math.min(85,w*0.75)))
            rim.addColorStop(0,glowLayer.brightSurface?"rgba(40,40,40,"+Math.min(0.86,0.40+0.22*fluidEnergy+0.17*pressEnergy)+")":"rgba(255,255,255,"+Math.min(0.90,0.47+0.28*fluidEnergy+0.17*pressEnergy)+")")
            rim.addColorStop(0.5,glowLayer.brightSurface?"rgba(40,40,40,"+(0.12+0.07*fluidEnergy)+")":"rgba(255,255,255,"+(0.18+0.09*fluidEnergy)+")")
            rim.addColorStop(1,"rgba(255,255,255,0.015)")
            c.lineWidth=1.05+0.35*fluidEnergy+0.80*pressEnergy;c.strokeStyle=rim;c.stroke()
        }
    }
}