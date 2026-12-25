import QtQuick
import QtQuick.Templates as T
import Yasb
import Yasb.Bar
import Yasb.Common

Bar {
    id: glass
    // Only horizontal bars have the optical profile; native blur remains available elsewhere.
    readonly property bool matched: !vertical && width >= 32 && height >= 8
    property bool textureAvailable: false
    property bool systemMotion: true
    readonly property bool reducedMotion: !systemMotion || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("PRISM_REDUCED_MOTION") === "1"
    property real docked: hasMaximizedWindow ? 1 : 0
    Behavior on docked { NumberAnimation { duration: glass.reducedMotion ? 0 : 240; easing.type: Easing.InOutCubic } }
    DataFolder { id: opticalData }
    function keyPart(s) {
        // Bounded keys: even long device names never become filesystem path components.
        if (!s) return ""
        let a = 2166136261, b = 5381
        for (let i = 0; i < s.length; ++i) {
            const u = s.charCodeAt(i)
            a = Math.imul(a ^ u, 16777619)
            b = Math.imul(b, 33) ^ u
        }
        return (a >>> 0).toString(16) + "-" + (b >>> 0).toString(16)
    }
    readonly property string monitorId: Screen.name || screenName
    readonly property string cacheFile: {
        const n = keyPart(name), m = keyPart(monitorId)
        if (!n || !m) return ""
        return opticalData.file("optics/" + n + "/" + m + "/glass.png")
    }
    readonly property string watcherPath: decodeURIComponent(Qt.resolvedUrl("optical-glass/watch-wallpaper.ps1").toString().replace(/^file:\/\/\//, ""))
    readonly property int logicalW: Screen.width
    readonly property int logicalH: Screen.height
    readonly property int barOriginX: Window.window ? Math.round(Window.window.x + x - Screen.virtualX) : 0
    readonly property int barOriginY: Window.window ? Math.round(Window.window.y + y - Screen.virtualY) : 0
    readonly property string geometryKey: [monitorId, logicalW, logicalH, barOriginX, barOriginY, Math.round(width), Math.round(height), cacheFile].join("|")
    onGeometryKeyChanged: if (readyForOptics) { textureAvailable = false; restartWatcher.restart() }
    property bool readyForOptics: false
    Component.onCompleted: { readyForOptics = true; restartWatcher.restart() }
    // YASB's Process stops its own child at destruction. A geometry change is debounced,
    // so dragging or DPI/rotation changes do not create many renderer processes.
    Timer {
        id: restartWatcher
        interval: 360
        onTriggered: {
            if (wallpaperWatcher.running) { wallpaperWatcher.kill(); restartWatcher.restart(); return }
            if (glass.matched && glass.cacheFile && glass.logicalW > 0 && glass.logicalH > 0) wallpaperWatcher.run()
        }
    }
    readonly property real insetX: 8*(1-docked)
    readonly property real insetY: 2*(1-docked)
    radius: 0
    padding: Math.round(22-11*docked)
    topPadding: 0
    bottomPadding: 0
    spacing: 12
    color: "transparent"
    border.width: 0
    backdropShapes: hasMaximizedWindow ? [{x:0,y:0,width:width,height:height,radius:0}] : [{x:8,y:2,width:Math.max(1,width-16),height:Math.max(1,height-4),radius:15}]
    onHasMaximizedWindowChanged: console.info("OpticalGlass compact mode: " + hasMaximizedWindow)

    Process {
        id: wallpaperWatcher
        command: [Environment.value("SystemRoot") + "/System32/WindowsPowerShell/v1.0/powershell.exe",
            "-NoLogo","-NoProfile","-NonInteractive","-WindowStyle","Hidden",
            "-File",glass.watcherPath,"-CacheFile",glass.cacheFile,"-MonitorName",glass.monitorId,
            "-LogicalWidth",String(glass.logicalW),"-LogicalHeight",String(glass.logicalH),
            "-BarWidth",String(Math.round(glass.width)),"-BarHeight",String(Math.round(glass.height)),
            "-BarX",String(glass.barOriginX),"-BarY",String(glass.barOriginY)]
        shell: false
        interval: 0
        timeout: 0
        format: "jsonLines"
        onReceived: value => {
            if (value && value.status === "ready" && value.glass && value.compact) {
                glass.systemMotion = value.motion !== false
                lens.source = ""; compact.source = ""
                Qt.callLater(() => {
                    lens.source = value.glass; compact.source = value.compact
                    glass.textureAvailable = true
                })
            } else { glass.textureAvailable = false }
        }
        onFailed: error => { glass.textureAvailable = false }
        onFinished: code => { if (code !== 0) glass.textureAvailable = false }
    }
    Rectangle {
        parent: glass.background
        x: glass.insetX; y: glass.insetY
        width: Math.max(1, glass.width-2*x)
        height: Math.max(1, glass.height-2*y)
        radius: 15*(1-glass.docked)
        color: glass.theme.bar.background
        visible: !glass.matched || !glass.textureAvailable || lens.status !== Image.Ready || compact.status !== Image.Ready
    }

    Image {
        id: lens
        parent: glass.background
        x: glass.insetX; y: glass.insetY
        width: Math.max(1, glass.width-2*x)
        height: Math.max(1, glass.height-2*y)
        source: ""
        fillMode: Image.Stretch
        smooth: true
        cache: false
        opacity: 1-glass.docked
        visible: glass.matched && glass.textureAvailable && status === Image.Ready && opacity>0
        onStatusChanged: if (status === Image.Ready) console.info("OpticalGlass floating texture ready: " + sourceSize.width + "x" + sourceSize.height)
    }
    Image {
        id: compact
        parent: glass.background
        anchors.fill: parent
        source: ""
        fillMode: Image.Stretch
        smooth: true
        cache: false
        opacity: glass.docked
        visible: glass.matched && glass.textureAvailable && status === Image.Ready && opacity>0
        onStatusChanged: if (status === Image.Ready) console.info("OpticalGlass compact texture ready: " + sourceSize.width + "x" + sourceSize.height)
    }
    // Both group capsules and hover highlights use the same bar-local coordinates.
    readonly property real groupHeight: Math.min(26, Math.max(0,height-8))
    readonly property real hoverHeight: Math.max(0, groupHeight-4)
    readonly property real groupPad: 7
    readonly property real hoverPad: 3

    function groupRect(slot) {
        return Qt.rect(leftPadding + slot.x + slot.contentStart - groupPad,
                       (height-groupHeight)/2,
                       slot.contentLength + groupPad*2, groupHeight)
    }
    function widgetRect(slot, child) {
        return Qt.rect(leftPadding + slot.x + slot.contentStart + child.x,
                       topPadding + slot.y + child.y,
                       child.width, child.height)
    }
    function isClockLens(child,depth) {
        if(!child)return false
        if(child.prismClockLens===true)return true
        if(depth<=0)return false
        for(const item of child.children)
            if(isClockLens(item,depth-1))return true
        return false
    }
    function highlightRect(slot, child) {
        const r = widgetRect(slot, child)
        const h=isClockLens(child,2) ? Math.min(24,groupHeight-1) : hoverHeight
        return Qt.rect(r.x-hoverPad, (height-h)/2,
                       r.width+2*hoverPad, h)
    }

    Repeater {
        parent: glass.background
        model: [glass.leftSlot, glass.centerSlot, glass.rightSlot]
        delegate: Rectangle {
            required property var modelData
            readonly property rect bounds: glass.groupRect(modelData)
            z: 1
            x: bounds.x
            y: bounds.y
            width: bounds.width
            height: bounds.height
            radius: height/2
            color: Qt.alpha("#101010",0.16)
            border.width: 1
            border.color: Qt.alpha("#ffffff",0.10)
            opacity: 1-glass.docked
            visible: modelData.contentLength>0 && opacity>0
        }
    }

    HoverHandler {
        id: barPointer
        // Without this, the Bar's default content alias makes the handler's
        // coordinates relative to its padded content area, not the whole bar.
        parent: glass
        target: null
        blocking: false
        onHoveredChanged: if (!hovered) glass.clearHoverGap()
        onPointChanged: if (glass.gapHeld && !glass.hoverHit && !glass.nearLens(glass.lensTo,point.position)) glass.clearHoverGap()
    }
    readonly property var hoverHit: barPointer.hovered ? hitAt(barPointer.point.position) : null
    function hitAt(p) {
        if (p.y < glass.insetY || p.y >= glass.height-glass.insetY) return null
        for (const slot of glass.slots) {
            for (const child of slot.content.children) {
                if (!child.visible || child.width <= 1 || child.height <= 1) continue
                const r = glass.widgetRect(slot, child)
                if (p.x >= r.x && p.x < r.x+r.width && p.y >= r.y && p.y < r.y+r.height)
                    return { widget: child, slot: slot }
            }
        }
        return null
    }
    readonly property rect hoverTarget: hoverHit
        ? glass.highlightRect(hoverHit.slot, hoverHit.widget)
        : Qt.rect(0,0,0,0)
    property var lastHoverSlot: null
    property Item lastHoverWidget: null
    property Item pressOwner: null
    property var pressSlot: null
    property point pressStart: Qt.point(0,0)
    property point pressLast: Qt.point(0,0)
    readonly property bool pressOwnerValid: pressOwner!==null && pressOwner.visible && pressOwner.enabled
    function validatePressOwner() {
        if(!pressOwnerValid && (pressHeld || Math.abs(pressPhase)>0.001))cancelPressVisual()
    }
    // Do not mutate a dependency from inside its binding evaluation.
    onPressOwnerValidChanged: Qt.callLater(glass.validatePressOwner)
    onVisibleChanged: if(!visible && (pressOwner || pressHeld))cancelPressVisual()
    readonly property rect paintedLens: pressOwner ? pressLensRect(movingLens,pressPhase,
        pressSlot ? groupRect(pressSlot) : Qt.rect(0,0,width,height)) : movingLens
    // A decorative, owner-captured gel press. No item, label or hit target scales.
    function pressLensRect(base,phase,limit) {
        phase=Math.max(-1,Math.min(1,phase))
        if(Math.abs(phase)<0.0001 || base.width<2 || base.height<2) return base
        const squeeze=Math.min(4,Math.max(2,base.height*0.11))
        const spread=Math.min(3,Math.max(2,base.width*0.06))
        const pop=Math.min(base.height>=23.5 && base.height<=24.5 ? 1 : 2,Math.max(1.5,base.height*0.075))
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
    property bool tracedPress: false
    readonly property bool traceBarPress: Environment.value("PRISM_PRESS_TRACE")==="1"
    property var tracedOwners: ({})
    readonly property bool ownsPressLens: pressOwnerValid && (pressHeld || pressRebound.running)
    readonly property real pressEnergy: Math.max(pressHeld ? 0.72 : 0, Math.abs(pressPhase))
    NumberAnimation {
        id: pressSqueeze
        target: glass; property: "pressPhase"; to: 1
        duration: 70; easing.type: Easing.OutCubic
    }
    SequentialAnimation {
        id: pressRebound
        NumberAnimation { target: glass; property: "pressPhase"; to: -1; duration: 75; easing.type: Easing.OutCubic }
        NumberAnimation { target: glass; property: "pressPhase"; to: 0; duration: 125; easing.type: Easing.OutCubic }
        onFinished: if (!pressHeld) pressOwner=null
    }
    function beginPressVisual() {
        pressSqueeze.stop(); pressRebound.stop()
        pressHeld=true
        if(reducedMotion) pressPhase=0
        else {
            // Rapid re-press begins from the currently rendered shape.
            pressSqueeze.start()
            if(!tracedPress) {
                tracedPress=true
                console.info("Prism Glass Press: bar active")
            }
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

    function barClickAt(item,p) {
        if(!item || !item.visible || !item.enabled || item.opacity<0.04)return false
        const inside=item.contains(item.mapFromItem(glass,p.x,p.y))
        if(item.clip && !inside)return false
        if(item.opticalSlider===true || (item as T.Slider) || (item as T.TextField))return false
        for(let i=item.children.length-1;i>=0;i--)
            if(barClickAt(item.children[i],p))return true
        if(!inside)return false
        if(item as T.AbstractButton)return true
        const area=item as MouseArea
        if(area && (area.acceptedButtons & Qt.LeftButton) && area.cursorShape!==Qt.SizeAllCursor && !area.drag.target)return true
        for(const obj of item.data)
            if(obj instanceof TapHandler && obj.enabled && (obj.acceptedButtons & Qt.LeftButton))return true
        return false
    }
    function tracePressHit(hit,eligible) {
        if(!traceBarPress || !hit)return
        let slotIndex=-1, widgetIndex=-1
        for(let i=0;i<slots.length;i++)if(slots[i]===hit.slot)slotIndex=i
        for(let i=0;i<hit.slot.content.children.length;i++)if(hit.slot.content.children[i]===hit.widget)widgetIndex=i
        const kind=String(hit.widget).split("(")[0]
        const key=slotIndex+":"+widgetIndex+":"+eligible
        if(tracedOwners[key])return
        tracedOwners[key]=true
        console.info("Prism Press trace slot="+slotIndex+" widget="+widgetIndex+" kind="+kind+" eligible="+eligible)
    }
    function beginBarPress(p) {
        const hit=hitAt(p)
        const eligible=!!hit && hit.widget.enabled && barClickAt(hit.widget,p)
        tracePressHit(hit,eligible)
        if(!eligible){cancelPressVisual();return}
        if(pressOwner && pressOwner!==hit.widget)cancelPressVisual()
        pressOwner=hit.widget;pressSlot=hit.slot;pressStart=p;pressLast=p
        const rect=highlightRect(hit.slot,hit.widget)
        lensTravel.stop();lensFrom=rect;lensTo=rect;lensProgress=1
        beginPressVisual()
    }
    function maintainBarPress(p,ending) {
        if(!pressOwner)return
        const hit=hitAt(p)
        if(!pressOwnerValid || !hit || hit.widget!==pressOwner || hit.slot!==pressSlot || movedBeyondPress(pressStart,p)) {
            cancelPressVisual();return
        }
        pressLast=p
        if(ending)endPressVisual()
    }
    // Qt delivers pointer events front-to-back. Observe before the child
    // MouseArea/TapHandler can take the exclusive grab, but never take one
    // ourselves. This transparent pane has no MouseArea or click action.
    Item {
        id: pressPane
        parent: glass
        anchors.fill: parent
        z: 10000
        PointHandler {
            id: barPressPointer
            target: null
            acceptedButtons: Qt.LeftButton
            onActiveChanged: if(active) glass.beginBarPress(point.position); else glass.maintainBarPress(glass.pressLast,true)
            // Qt resets handlerPoint to (0,0) when inactive. Retain the last
            // pressed position; local pane coordinates are bar coordinates.
            onPointChanged: if(active && glass.pressHeld && (point.pressedButtons & Qt.LeftButton)) glass.maintainBarPress(point.position,false)
            onCanceled: glass.cancelPressVisual()
        }
    }

    // Adjacent controls share a lens, not a second click target. Geometry is
    // evaluated in local logical pixels; distant controls must never sweep.
    function sameLensRect(a,b) {
        return Math.abs(a.x-b.x)<0.05 && Math.abs(a.y-b.y)<0.05
            && Math.abs(a.width-b.width)<0.05 && Math.abs(a.height-b.height)<0.05
    }
    function adjacentLens(a,b) {
        if (a.width<2 || a.height<2 || b.width<2 || b.height<2) return false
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
    property bool tracedGlide: false
    readonly property real lensEnergy: reducedMotion ? 0 : Math.sin(Math.PI*lensProgress)
    property rect lensFrom: Qt.rect(0,0,0,0)
    property rect lensTo: Qt.rect(0,0,0,0)
    property real lensProgress: 1
    readonly property rect movingLens: lensBetween(lensFrom,lensTo,lensProgress)
    NumberAnimation {
        id: lensTravel
        target: glass
        property: "lensProgress"
        from: 0; to: 1; duration: 215
        // Geometry easing is calculated once in lensBetween.
        easing.type: Easing.Linear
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
            if (!tracedGlide) {
                tracedGlide=true
                console.info("Prism Fluid C: adjacent lens glide ("+
                    Math.round(old.width)+"x"+Math.round(old.height)+" -> "+
                    Math.round(rect.width)+"x"+Math.round(rect.height)+")")
            }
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

    function clearHoverGap() {
        gapBridge.stop(); gapHeld=false
        lastHoverSlot=null; lastHoverWidget=null
    }
    Timer {
        id: gapBridge
        interval: 65; repeat: false
        onTriggered: glass.clearHoverGap()
    }
    onHoverTargetChanged: {
        // A native click may open a popup and withdraw bar hover during release.
        // Actual drags/leave while held are handled by the passive point
        // stream; a valid released pop is allowed to finish once (200 ms).
        if(pressOwner && hoverHit && (hoverHit.widget!==pressOwner || hoverHit.slot!==pressSlot))cancelPressVisual()
        if (!hoverHit) {
            if (!reducedMotion && barPointer.hovered && lastHoverWidget &&
                    nearLens(lensTo,barPointer.point.position)) {
                if (!gapHeld) {gapHeld=true; gapBridge.start()}
            } else clearHoverGap()
            return
        }
        const next=hoverHit
        const same=lastHoverWidget===next.widget
        const glide=!glass.reducedMotion && (gapHeld || hoverGlow.opacity>0.2) &&
            lastHoverSlot===next.slot && !same
        gapBridge.stop(); gapHeld=false
        placeLens(hoverTarget,glide,same)
        lastHoverSlot=next.slot; lastHoverWidget=next.widget
    }

    Canvas {
        id: hoverGlow
        parent: glass.background
        z: 3
        x: glass.paintedLens.x
        y: glass.paintedLens.y
        width: glass.paintedLens.width
        height: glass.paintedLens.height
        opacity: glass.hoverHit || glass.ownsPressLens ? 1 : glass.gapHeld ? 0.68 : 0
        visible: opacity > 0.001 && width > 0
        antialiasing: true
        property real lightX: !glass.reducedMotion && glass.ownsPressLens ? Math.max(0,Math.min(width,glass.pressLast.x-x)) :
            (glass.hoverHit || glass.gapHeld) && !glass.reducedMotion ? Math.max(0,Math.min(width,barPointer.point.position.x-x)) : width/2
        property real lightY: !glass.reducedMotion && glass.ownsPressLens ? Math.max(0,Math.min(height,glass.pressLast.y-y)) :
            (glass.hoverHit || glass.gapHeld) && !glass.reducedMotion ? Math.max(0,Math.min(height,barPointer.point.position.y-y)) : height/2
        Behavior on lightX { NumberAnimation { duration: glass.reducedMotion ? 0 : 120; easing.type: Easing.OutQuad } }
        Behavior on lightY { NumberAnimation { duration: glass.reducedMotion ? 0 : 120; easing.type: Easing.OutQuad } }
        Behavior on opacity {
            NumberAnimation { duration: glass.reducedMotion ? 0 : 105; easing.type: Easing.OutCubic }
        }
        readonly property real fluidEnergy: glass.reducedMotion || !(glass.hoverHit || glass.gapHeld) ? 0 :
            Math.max(glass.lensEnergy,Math.min(0.72,Math.hypot(lightX-Math.max(0,Math.min(width,barPointer.point.position.x-x)),
                lightY-Math.max(0,Math.min(height,barPointer.point.position.y-y)))/22))
        readonly property real pressEnergy: glass.pressEnergy
        onPressEnergyChanged: if (visible) requestPaint()
        onFluidEnergyChanged: if (visible) requestPaint()
        onLightXChanged: if (visible) requestPaint()
        onLightYChanged: if (visible) requestPaint()
        onXChanged: if (visible) requestPaint()
        onYChanged: if (visible) requestPaint()
        onWidthChanged: if (visible) requestPaint()
        onHeightChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onAvailableChanged: if (available && visible) requestPaint()
        Connections {
            target: glass
            function onDockedChanged() { if (hoverGlow.visible) hoverGlow.requestPaint() }
        }

        onPaint: {
            const c = getContext("2d")
            if (!c || width < 2 || height < 2) return
            c.reset()
            c.clearRect(0,0,width,height)
            const w = width, h = height, r = h/2
            const px = Math.max(0,Math.min(w,lightX))
            const py = Math.max(0,Math.min(h,lightY))
            c.save()
            c.beginPath()
            c.roundedRect(0.5,0.5,w-1,h-1,r-0.5,r-0.5)
            c.clip()
            // Re-use the wallpaper texture, not a screenshot. Each scanline
            // bends at the rounded lens rim and magnifies the material subtly.
            const image = glass.docked > 0.5 ? compact : lens
            if (!glass.reducedMotion && glass.matched && glass.textureAvailable && image.status === Image.Ready) {
                const sx = image.sourceSize.width / image.width
                const sy = image.sourceSize.height / image.height
                c.globalAlpha = 0.34
                for (let row=0; row<h; row+=2) {
                    const t = (row+1-h/2)/(h/2)
                    const bend = 0.07 + 0.11*Math.pow(Math.abs(t),3)
                    const sw = Math.max(1,w*(1-bend)*sx)
                    // A fractional final row can round to a null QImage source rectangle.
                    const sh = Math.max(1,Math.min(2,h-row)*sy*0.90)
                    const ox = Math.max(0,Math.min(image.sourceSize.width-sw,(x-image.x+w*bend/2+(px-w/2)*0.035)*sx))
                    const oy = Math.max(0,Math.min(image.sourceSize.height-sh,(y-image.y+h/2+(row-h/2)*0.90)*sy))
                    c.drawImage(image,ox,oy,sw,sh,0,row,w,Math.min(2,h-row))
                }
                c.globalAlpha = 1
            }
            // A nearly transparent body; the localized specular light, rather
            // than a uniform white outline, communicates the glass surface.
            const shine = c.createRadialGradient(px,py-3,0,px,py-3,Math.max(23,Math.min(68,w*0.65)))
            shine.addColorStop(0,"rgba(255,255,255,"+(0.19+0.075*fluidEnergy+0.04*pressEnergy)+")")
            shine.addColorStop(0.32,"rgba(255,255,255,0.09)")
            shine.addColorStop(1,"rgba(255,255,255,0.015)")
            c.fillStyle = shine
            c.fillRect(0,0,w,h)
            const lower = c.createLinearGradient(0,0,0,h)
            lower.addColorStop(0,"rgba(255,255,255,0.045)")
            lower.addColorStop(0.6,"rgba(255,255,255,0)")
            lower.addColorStop(1,"rgba(0,0,0,0.085)")
            c.fillStyle = lower
            c.fillRect(0,0,w,h)
            c.restore()
            c.beginPath()
            c.roundedRect(0.65,0.65,w-1.3,h-1.3,r-0.65,r-0.65)
            const rim = c.createRadialGradient(px,Math.max(-4,py-6),0,px,Math.max(-4,py-6),Math.max(18,Math.min(45,w*0.7)))
            rim.addColorStop(0,"rgba(255,255,255,"+Math.min(0.90,0.47+0.28*fluidEnergy+0.17*pressEnergy)+")")
            rim.addColorStop(0.5,"rgba(255,255,255,"+(0.19+0.09*fluidEnergy)+")")
            rim.addColorStop(1,"rgba(255,255,255,0.015)")
            c.lineWidth = 1.1+0.35*fluidEnergy+0.80*pressEnergy
            c.strokeStyle = rim
            c.stroke()
        }
    }
    Timer {
        id: geometryAudit
        interval: 700
        running: true
        repeat: false
        onTriggered: {
            let count = 0, mismatches = 0
            for (const slot of glass.slots) {
                const group = glass.groupRect(slot)
                for (const child of slot.content.children) {
                    if (!child.visible || child.width <= 1 || child.height <= 1) continue
                    count++
                    const r = glass.widgetRect(slot, child)
                    const mapped = child.mapToItem(glass, 0, 0)
                    const h = glass.highlightRect(slot, child)
                    if (Math.abs(mapped.x-r.x)>0.1 || Math.abs(mapped.y-r.y)>0.1 ||
                        h.x<group.x || h.x+h.width>group.x+group.width ||
                        h.y<group.y || h.y+h.height>group.y+group.height)
                        mismatches++
                }
            }
            console.info("OpticalGlass alignment audit: " + count + " widgets, " + mismatches +
                         " mismatches; compact=" + glass.hasMaximizedWindow +
                         "; handlerParentMatches=" + (barPointer.parent === glass))
        }
    }
    Connections {
        target: glass
        function onHasMaximizedWindowChanged() { geometryAudit.restart() }
    }
}
