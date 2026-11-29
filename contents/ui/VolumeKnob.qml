import QtQuick
import "Themes.js" as Themes

Item {
    id: knob

    property real value: 0.5
    property bool muted: false
    property string glowColor: "#ff7a59"
    property string edgeColor: "#cc4c2c"
    property string arcColor: "#ffded6"
    property bool showHaloGlow: false
    // "watchInside" (Option B), "watchOuter" (Option A), "amp10" (Option C), "chronoCurved" (Option D), "none"
    property string dialStyle: "watchInside"
    property real wheelStep: 0.02
    property bool interactive: true
    property bool dragging: false

    signal volumeEdited(real newValue, bool isDragging)
    signal muteToggled()

    implicitWidth: 160
    implicitHeight: 160

    onValueChanged: canvas.requestPaint()
    onMutedChanged: canvas.requestPaint()
    onGlowColorChanged: canvas.requestPaint()
    onEdgeColorChanged: canvas.requestPaint()
    onArcColorChanged: canvas.requestPaint()
    onShowHaloGlowChanged: canvas.requestPaint()
    onDialStyleChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true

        onAvailableChanged: {
            if (available) {
                requestPaint();
            }
        }

        function mixChannel(a, b, t) {
            return Math.round(a + (b - a) * t);
        }

        function mixColor(c0, c1, t) {
            return "rgb(" +
                mixChannel(c0[0], c1[0], t) + "," +
                mixChannel(c0[1], c1[1], t) + "," +
                mixChannel(c0[2], c1[2], t) + ")";
        }

        function degToRad(d) {
            return d * Math.PI / 180.0;
        }

        function valToRad(frac) {
            var f = Math.max(0.0, Math.min(1.0, frac));
            return degToRad(135.0 + 270.0 * f);
        }

        function drawArcPath(ctx, cx, cy, radius, frac) {
            var f = Math.max(0.001, Math.min(1.0, frac));
            ctx.beginPath();
            ctx.arc(cx, cy, radius, degToRad(135.0), degToRad(135.0 + 270.0 * f), false);
            ctx.stroke();
        }

        function drawLed(ctx, cx, cy, faceR, dx, dy, core, glowRadius, level) {
            level = Math.max(0.0, Math.min(1.0, level));
            ctx.save();

            // Clipped red halo spilling onto the dark knob face
            if (level > 0.01) {
                ctx.save();
                ctx.beginPath();
                ctx.arc(cx, cy, faceR, 0, Math.PI * 2);
                ctx.clip();

                var halo = ctx.createRadialGradient(dx, dy, 0, dx, dy, glowRadius);
                halo.addColorStop(0.0,  "rgba(255,40,70," + ((215 / 255) * level).toFixed(4) + ")");
                halo.addColorStop(0.22, "rgba(255,40,70," + ((135 / 255) * level).toFixed(4) + ")");
                halo.addColorStop(0.50, "rgba(255,40,70," + ((55 / 255) * level).toFixed(4) + ")");
                halo.addColorStop(1.0,  "rgba(255,40,70,0)");
                ctx.fillStyle = halo;
                ctx.beginPath();
                ctx.arc(dx, dy, glowRadius, 0, Math.PI * 2);
                ctx.fill();
                ctx.restore();
            }

            // Crisp LED dome with off-center specular highlight
            var offHi = [0x6a, 0x4a, 0x55], offMid = [0x4a, 0x2c, 0x36], offLo = [0x2a, 0x1a, 0x20];
            var onHi  = [0xff, 0x8a, 0x9a], onMid  = [0xff, 0x2d, 0x4a], onLo  = [0xb3, 0x00, 0x1e];
            var lx = dx - core * 0.3;
            var ly = dy - core * 0.3;
            var light = ctx.createRadialGradient(lx, ly, 0, lx, ly, core * 1.2);
            light.addColorStop(0.0,  mixColor(offHi,  onHi,  level));
            light.addColorStop(0.45, mixColor(offMid, onMid, level));
            light.addColorStop(1.0,  mixColor(offLo,  onLo,  level));
            ctx.fillStyle = light;
            ctx.beginPath();
            ctx.arc(dx, dy, core, 0, Math.PI * 2);
            ctx.fill();

            ctx.restore();
        }

        function drawDialScale(ctx, cx, cy, style, v, muted, arcHex) {
            if (style === "none") {
                return;
            }
            var litMajor = Themes.withAlpha(arcHex, 0.96);
            var litMinor = Themes.withAlpha(arcHex, 0.65);
            var litNum   = Themes.withAlpha(arcHex, 0.96);
            var offMajor = "rgba(255,255,255,0.42)";
            var offMinor = "rgba(255,255,255,0.22)";
            var offNum   = "rgba(255,255,255,0.48)";

            if (style === "watchInside" || style === "chronoCurved") {
                // Option B (upright) & Option D (curved): 50 ticks hugging inside arc + 0..100 every 10
                var curved = (style === "chronoCurved");
                for (var i = 0; i <= 50; i++) {
                    var frac = i / 50.0;
                    var a = valToRad(frac);
                    var isTen = (i % 5 === 0);
                    var rOut = 77.5;
                    var rIn = isTen ? 70.5 : 73.5;
                    var lit = !muted && (frac <= v + 0.001);

                    ctx.strokeStyle = lit ? (isTen ? litMajor : litMinor) : (isTen ? offMajor : offMinor);
                    ctx.lineWidth = isTen ? 1.3 : 0.75;
                    ctx.lineCap = "round";
                    ctx.beginPath();
                    ctx.moveTo(cx + rIn * Math.cos(a), cy + rIn * Math.sin(a));
                    ctx.lineTo(cx + rOut * Math.cos(a), cy + rOut * Math.sin(a));
                    ctx.stroke();

                    if (isTen) {
                        var num = i * 2;
                        var rNum = 60.5;
                        ctx.save();
                        ctx.font = "500 6.2px 'Noto Sans'";
                        ctx.textAlign = "center";
                        ctx.textBaseline = "middle";
                        ctx.fillStyle = lit ? litNum : offNum;
                        if (curved) {
                            ctx.translate(cx + rNum * Math.cos(a), cy + rNum * Math.sin(a));
                            ctx.rotate(a + Math.PI / 2);
                            ctx.fillText(String(num), 0, 0);
                        } else {
                            ctx.fillText(String(num), cx + rNum * Math.cos(a), cy + rNum * Math.sin(a));
                        }
                        ctx.restore();
                    }
                }
            } else if (style === "watchOuter") {
                // Option A: 50 ticks inside gap + upright 0, 20, 40, 60, 80, 100 outside arc
                for (var j = 0; j <= 50; j++) {
                    var fA = j / 50.0;
                    var aA = valToRad(fA);
                    var isMajor20 = (j % 10 === 0);
                    var isMid10 = (j % 5 === 0);
                    var rOutA = 68.5;
                    var rInA = isMajor20 ? 59.0 : (isMid10 ? 61.5 : 64.0);
                    var litA = !muted && (fA <= v + 0.001);

                    ctx.strokeStyle = litA ? (isMajor20 ? litMajor : litMinor) : (isMajor20 ? offMajor : offMinor);
                    ctx.lineWidth = isMajor20 ? 1.4 : (isMid10 ? 1.1 : 0.75);
                    ctx.lineCap = "round";
                    ctx.beginPath();
                    ctx.moveTo(cx + rInA * Math.cos(aA), cy + rInA * Math.sin(aA));
                    ctx.lineTo(cx + rOutA * Math.cos(aA), cy + rOutA * Math.sin(aA));
                    ctx.stroke();

                    if (isMajor20) {
                        var numA = j * 2;
                        var rNumA = 83.0;
                        ctx.save();
                        ctx.font = "500 6.8px 'Noto Sans'";
                        ctx.textAlign = "center";
                        ctx.textBaseline = "middle";
                        ctx.fillStyle = litA ? litNum : offNum;
                        ctx.fillText(String(numA), cx + rNumA * Math.cos(aA), cy + rNumA * Math.sin(aA));
                        ctx.restore();
                    }
                }
            } else if (style === "amp10") {
                // Option C: 40 ticks inside gap + upright 0..10 outside arc
                for (var k = 0; k <= 40; k++) {
                    var fC = k / 40.0;
                    var aC = valToRad(fC);
                    var isUnit = (k % 4 === 0);
                    var isHalf = (k % 2 === 0);
                    var rOutC = 68.5;
                    var rInC = isUnit ? 59.0 : (isHalf ? 62.0 : 64.5);
                    var litC = !muted && (fC <= v + 0.001);

                    ctx.strokeStyle = litC ? (isUnit ? litMajor : litMinor) : (isUnit ? offMajor : offMinor);
                    ctx.lineWidth = isUnit ? 1.35 : (isHalf ? 0.95 : 0.7);
                    ctx.lineCap = "round";
                    ctx.beginPath();
                    ctx.moveTo(cx + rInC * Math.cos(aC), cy + rInC * Math.sin(aC));
                    ctx.lineTo(cx + rOutC * Math.cos(aC), cy + rOutC * Math.sin(aC));
                    ctx.stroke();

                    if (isUnit) {
                        var numC = k / 4;
                        var rNumC = 82.5;
                        ctx.save();
                        ctx.font = "500 7.2px 'Noto Sans'";
                        ctx.textAlign = "center";
                        ctx.textBaseline = "middle";
                        ctx.fillStyle = litC ? litNum : offNum;
                        ctx.fillText(String(numC), cx + rNumC * Math.cos(aC), cy + rNumC * Math.sin(aC));
                        ctx.restore();
                    }
                }
            }
        }

        onPaint: {
            var ctx = getContext("2d");
            if (!ctx || width <= 0 || height <= 0) {
                return;
            }

            ctx.save();
            ctx.clearRect(0, 0, width, height);

            var side = Math.min(width, height);
            var effectiveStyle = (side < 72) ? "none" : (knob.dialStyle || "watchInside");
            var logicalSize = (effectiveStyle === "none") ? 150.0 : 180.0;
            var cx = logicalSize / 2.0;
            var cy = logicalSize / 2.0;
            var scale = side / logicalSize;

            ctx.translate((width - side) / 2.0, (height - side) / 2.0);
            ctx.scale(scale, scale);

            var v = Math.max(0.0, Math.min(1.0, knob.value));

            // Proportions per dial layout
            var knobScale = 1.0;
            var arcR = 69.0;
            if (effectiveStyle === "watchInside" || effectiveStyle === "chronoCurved") {
                knobScale = 0.87;
                arcR = 82.0;
            } else if (effectiveStyle === "watchOuter" || effectiveStyle === "amp10") {
                knobScale = 0.96;
                arcR = 73.0;
            }

            var recessR = 57.0 * knobScale;
            var ringR = 50.0 * knobScale;
            var ringW = 8.0 * knobScale;
            var faceR = 46.0 * knobScale;

            // 1. Optional outer ambient backlight glow (off by default)
            if (knob.showHaloGlow) {
                var haloR = (effectiveStyle === "none") ? 75.0 : Math.min(cx, arcR + 7.0);
                ctx.save();
                ctx.globalAlpha = knob.muted ? (0.35 * 0.35) : (0.35 + 0.65 * v);
                var backGlow = ctx.createRadialGradient(cx, cy, 0, cx, cy, haloR);
                backGlow.addColorStop(0.68, Themes.withAlpha(knob.glowColor, 0.0));
                backGlow.addColorStop(0.80, Themes.withAlpha(knob.glowColor, 0.95));
                backGlow.addColorStop(0.90, Themes.withAlpha(knob.edgeColor, 0.35));
                backGlow.addColorStop(1.00, Themes.withAlpha(knob.edgeColor, 0.0));
                ctx.fillStyle = backGlow;
                ctx.beginPath();
                ctx.arc(cx, cy, haloR, 0, Math.PI * 2);
                ctx.fill();
                ctx.restore();
            }

            // 2. Background 270-degree track arc
            ctx.lineCap = "round";
            ctx.strokeStyle = knob.showHaloGlow ? Themes.PALETTE.rest : "rgba(255,255,255,0.20)";
            ctx.lineWidth = 3;
            drawArcPath(ctx, cx, cy, arcR, 1.0);

            // 3. Lit volume progress arc
            if (!knob.muted && v > 0.001) {
                if (knob.showHaloGlow) {
                    ctx.save();
                    ctx.globalAlpha = 0.22;
                    ctx.strokeStyle = knob.glowColor;
                    ctx.lineWidth = 9;
                    ctx.lineCap = "round";
                    drawArcPath(ctx, cx, cy, arcR, v);
                    ctx.restore();
                }

                ctx.strokeStyle = knob.arcColor;
                ctx.lineWidth = 3;
                ctx.lineCap = "round";
                drawArcPath(ctx, cx, cy, arcR, v);
            }

            // 4. Watch-dial ruler tick marks & small volume scale numbers
            drawDialScale(ctx, cx, cy, effectiveStyle, v, knob.muted, knob.arcColor);

            // 5. Deep dark recess behind knob bezel
            ctx.fillStyle = "#070608";
            ctx.beginPath();
            ctx.arc(cx, cy, recessR, 0, Math.PI * 2);
            ctx.fill();

            // 6. Brushed silver metallic bezel ring
            var ringGrad = ctx.createLinearGradient(
                cx - 50.0 * knobScale, cy - 50.0 * knobScale,
                cx + 50.0 * knobScale, cy + 50.0 * knobScale
            );
            ringGrad.addColorStop(0.00, "#f4f4f6");
            ringGrad.addColorStop(0.35, "#bcbcc2");
            ringGrad.addColorStop(0.68, "#626268");
            ringGrad.addColorStop(1.00, "#d4d4da");
            ctx.strokeStyle = ringGrad;
            ctx.lineWidth = ringW;
            ctx.beginPath();
            ctx.arc(cx, cy, ringR, 0, Math.PI * 2);
            ctx.stroke();

            // Subtle dark hairline around outer bezel edge
            ctx.strokeStyle = "rgba(0,0,0,0.549)";
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.arc(cx, cy, 54.2 * knobScale, 0, Math.PI * 2);
            ctx.stroke();

            // 7. Dark matte concave knob face
            var faceGrad = ctx.createRadialGradient(
                cx - 8.0 * knobScale, cy - 13.0 * knobScale, 0,
                cx - 8.0 * knobScale, cy - 13.0 * knobScale, 70.0 * knobScale
            );
            faceGrad.addColorStop(0.0, "#2f2d33");
            faceGrad.addColorStop(0.7, "#17161a");
            faceGrad.addColorStop(1.0, "#0b0a0c");
            ctx.fillStyle = faceGrad;
            ctx.strokeStyle = "rgba(0,0,0,0.6)";
            ctx.lineWidth = 1.5;
            ctx.beginPath();
            ctx.arc(cx, cy, faceR, 0, Math.PI * 2);
            ctx.fill();
            ctx.stroke();

            // 8. Top-left soft specular sheen arc
            ctx.strokeStyle = "rgba(255,255,255,0.0706)";
            ctx.lineWidth = 6.0 * knobScale;
            ctx.lineCap = "round";
            ctx.beginPath();
            ctx.arc(cx, cy, 38.0 * knobScale, degToRad(205.0), degToRad(290.0), false);
            ctx.stroke();

            // 9. Two thin red backlit rings (inner face + outer silver bezel)
            if (!knob.muted) {
                var rings = [
                    { radius: 46.0 * knobScale, lineAlpha: 175 / 255, glowAlpha: 38 / 255 },
                    { radius: 54.0 * knobScale, lineAlpha: 105 / 255, glowAlpha: 13 / 255 }
                ];
                for (var rIdx = 0; rIdx < rings.length; rIdx++) {
                    var rg = rings[rIdx];
                    ctx.strokeStyle = "rgba(255,40,70," + rg.glowAlpha.toFixed(4) + ")";
                    ctx.lineWidth = 4.0 * knobScale;
                    ctx.beginPath();
                    ctx.arc(cx, cy, rg.radius, 0, Math.PI * 2);
                    ctx.stroke();

                    ctx.strokeStyle = "rgba(255,40,70," + rg.lineAlpha.toFixed(4) + ")";
                    ctx.lineWidth = 0.9;
                    ctx.beginPath();
                    ctx.arc(cx, cy, rg.radius, 0, Math.PI * 2);
                    ctx.stroke();
                }
            }

            // 10. Red LED volume position indicator dot
            var dotAngle = valToRad(v);
            var dotX = cx + 35.0 * knobScale * Math.cos(dotAngle);
            var dotY = cy + 35.0 * knobScale * Math.sin(dotAngle);
            drawLed(
                ctx, cx, cy, faceR,
                dotX, dotY,
                4.2 * knobScale,
                22.0 * knobScale,
                knob.muted ? 0.0 : (0.75 + 0.25 * v)
            );

            ctx.restore();
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        enabled: knob.interactive
        cursorShape: Qt.SizeVerCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        hoverEnabled: true

        property real startX: 0
        property real startY: 0
        property real startVal: 0

        onPressed: function(mouse) {
            if (mouse.button === Qt.MiddleButton) {
                knob.muteToggled();
                return;
            }
            knob.dragging = true;
            startX = mouse.x;
            startY = mouse.y;
            startVal = knob.value;
        }

        onPositionChanged: function(mouse) {
            if (!knob.dragging) {
                return;
            }
            var delta = (-(mouse.y - startY) + (mouse.x - startX)) / 250.0;
            var next = Math.max(0.0, Math.min(1.0, startVal + delta));
            knob.volumeEdited(next, true);
        }

        onReleased: function(mouse) {
            if (knob.dragging) {
                knob.dragging = false;
                knob.volumeEdited(knob.value, false);
            }
        }

        onCanceled: {
            knob.dragging = false;
        }

        onWheel: function(wheel) {
            var dir = wheel.angleDelta.y > 0 ? 1 : (wheel.angleDelta.y < 0 ? -1 : 0);
            if (dir !== 0) {
                var next = Math.max(0.0, Math.min(1.0, knob.value + dir * knob.wheelStep));
                knob.volumeEdited(next, false);
            }
        }
    }
}
