import QtQuick

Canvas {
    id: chart

    required property list<real> samples
    required property color ink
    property color gridColor: "transparent"
    property bool showGrid: true
    property bool stretchHistory: false
    property bool active: visible
    property real maximum: 100
    property bool filled: true
    property bool showEndpoint: filled
    property real progress: 1
    property real oldestSample: NaN
    property real outgoingSample: NaN
    property int previousCount: 0

    onSamplesChanged: {
        const count = samples.length
        outgoingSample = count === previousCount ? oldestSample : NaN
        oldestSample = count > 0 ? samples[0] : NaN
        previousCount = count
        if (active && count > 1)
            sampleMotion.restart()
        else
            requestPaint()
    }
    onActiveChanged: {
        if (!active) {
            sampleMotion.stop()
            progress = 1
        }
        requestPaint()
    }
    onProgressChanged: requestPaint()
    onInkChanged: requestPaint()
    onGridColorChanged: requestPaint()
    onShowGridChanged: requestPaint()
    onStretchHistoryChanged: requestPaint()
    onMaximumChanged: requestPaint()
    onFilledChanged: requestPaint()
    onShowEndpointChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onAvailableChanged: requestPaint()

    NumberAnimation {
        id: sampleMotion
        target: chart
        property: "progress"
        from: 0
        to: 1
        duration: 520
        easing.type: Easing.InOutSine
    }

    function sampleY(value: real): real {
        return 3 + (height - 6) * (1 - Math.max(0, Math.min(value / maximum, 1)))
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        if (showGrid) {
            ctx.strokeStyle = gridColor
            ctx.lineWidth = 1
            ctx.beginPath()
            for (const y of [0.5, Math.floor(height / 2) + 0.5, height - 0.5]) {
                ctx.moveTo(0, y)
                ctx.lineTo(width, y)
            }
            ctx.stroke()
        }
        if (samples.length === 0)
            return

        const right = width - 3
        const last = samples.length - 1
        const step = Math.max(0, right - 3) / (stretchHistory ? Math.max(1, last) : 59)
        // Earlier samples move left while the new endpoint grows from the previous value.
        const shift = step * (1 - progress)
        const firstX = last === 0 ? right : right - last * step + shift
        const hasOutgoing = progress < 1 && Number.isFinite(outgoingSample)
        const startX = hasOutgoing ? firstX - step : firstX
        const previousValue = samples[Math.max(last - 1, 0)]
        const tipY = sampleY(previousValue + (samples[last] - previousValue) * progress)
        let fromX = startX
        let fromY = sampleY(hasOutgoing ? outgoingSample : samples[0])

        ctx.save()
        ctx.beginPath()
        ctx.rect(3, 0, width - 3, height)
        ctx.clip()
        ctx.beginPath()
        ctx.moveTo(fromX, fromY)
        for (let i = hasOutgoing ? 0 : 1; i <= last; ++i) {
            const x = i === last ? right : firstX + i * step
            const y = i === last ? tipY : sampleY(samples[i])
            const middle = (fromX + x) / 2
            ctx.bezierCurveTo(middle, fromY, middle, y, x, y)
            fromX = x
            fromY = y
        }

        ctx.lineWidth = filled || showEndpoint ? 2 : 1.5
        ctx.lineJoin = "round"
        ctx.strokeStyle = ink
        ctx.stroke()
        if (filled) {
            ctx.lineTo(right, height)
            ctx.lineTo(startX, height)
            ctx.closePath()
            const fill = ctx.createLinearGradient(0, 0, 0, height)
            fill.addColorStop(0, Qt.alpha(ink, 0.26))
            fill.addColorStop(1, Qt.alpha(ink, 0.03))
            ctx.fillStyle = fill
            ctx.fill()
        }
        ctx.restore()

        if (showEndpoint) {
            ctx.beginPath()
            ctx.arc(right, tipY, 3, 0, 2 * Math.PI)
            ctx.fillStyle = ink
            ctx.fill()
        }
    }
}
