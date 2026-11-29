.pragma library

var PALETTE = {
    card: "#2b2734",
    cardBorder: "#3d3346",
    button: "#302737",
    buttonHover: "#3a2f42",
    buttonBorder: "#57445f",
    on: "#61334f",
    onHover: "#6b3a58",
    onBorder: "#ef89b5",
    text: "#f2edf3",
    text2: "#d9c9df",
    muted: "#bdb0c4",
    rest: "#3a3143"
};

var PRESETS = [
    { key: "copper",   label: "Copper (Default)", glow: "#ff7a59", edge: "#cc4c2c", arc: "#ffded6" },
    { key: "nour",     label: "Nour pink",        glow: "#f45a8f", edge: "#fa316e", arc: "#ffc1d6" },
    { key: "sunset",   label: "Sunset",           glow: "#ff7a59", edge: "#e8366f", arc: "#ffe0c2" },
    { key: "ocean",    label: "Ocean",            glow: "#3a9bf0", edge: "#6a5cf5", arc: "#d4f3ff" },
    { key: "aurora",   label: "Aurora",           glow: "#41c9c9", edge: "#a06bff", arc: "#dcfff0" },
    { key: "gold",     label: "Gold",             glow: "#e8b04a", edge: "#d0812b", arc: "#fff1cf" },
    { key: "moon",     label: "Moonlight",        glow: "#c9c3d6", edge: "#ffffff", arc: "#ffffff" },
    { key: "ruby",     label: "Ruby",             glow: "#e0334f", edge: "#a8173a", arc: "#ffd0d6" },
    { key: "coral",    label: "Coral",            glow: "#ff7a66", edge: "#e84b5a", arc: "#ffe3da" },
    { key: "mint",     label: "Mint",             glow: "#4fd6a5", edge: "#1fa37f", arc: "#e2fff3" },
    { key: "lavender", label: "Lavender",         glow: "#a98bff", edge: "#7a5cf0", arc: "#efe6ff" },
    { key: "ice",      label: "Ice",              glow: "#9fdcff", edge: "#5aa9e6", arc: "#ffffff" },
    { key: "ember",    label: "Ember",            glow: "#ff8a3d", edge: "#e2402b", arc: "#fff0cc" },
    { key: "custom",   label: "Custom colour",    glow: "#ff7a59", edge: "#cc4c2c", arc: "#ffded6" }
];

function parseHex(hex) {
    var clean = String(hex || "#ff7a59").replace(/^#/, "").trim();
    var a = 1.0, r = 255, g = 122, b = 89;
    if (clean.length === 8) {
        a = parseInt(clean.slice(0, 2), 16) / 255.0;
        r = parseInt(clean.slice(2, 4), 16);
        g = parseInt(clean.slice(4, 6), 16);
        b = parseInt(clean.slice(6, 8), 16);
    } else if (clean.length === 6) {
        r = parseInt(clean.slice(0, 2), 16);
        g = parseInt(clean.slice(2, 4), 16);
        b = parseInt(clean.slice(4, 6), 16);
    }
    if (isNaN(r) || isNaN(g) || isNaN(b)) {
        return { r: 255, g: 122, b: 89, a: 1.0 };
    }
    return { r: r, g: g, b: b, a: isNaN(a) ? 1.0 : a };
}

function withAlpha(hex, alpha) {
    var c = parseHex(hex);
    var outA = Math.max(0.0, Math.min(1.0, alpha * c.a));
    return "rgba(" + c.r + "," + c.g + "," + c.b + "," + outA.toFixed(4) + ")";
}

function withAlphaHex(hex, alpha) {
    var c = parseHex(hex);
    var outA = Math.max(0.0, Math.min(1.0, alpha * c.a));
    function part(n) {
        var clamped = Math.max(0, Math.min(255, Math.round(n)));
        var s = clamped.toString(16);
        return s.length < 2 ? "0" + s : s;
    }
    return "#" + part(outA * 255) + part(c.r) + part(c.g) + part(c.b);
}

function rgbToHex(r, g, b) {
    function part(n) {
        var clamped = Math.max(0, Math.min(255, Math.round(n)));
        var s = clamped.toString(16);
        return s.length < 2 ? "0" + s : s;
    }
    return "#" + part(r) + part(g) + part(b);
}

function hsvToHex(h, s, v) {
    var hh = ((h % 360) + 360) % 360 / 60.0;
    s = Math.max(0.0, Math.min(1.0, s));
    v = Math.max(0.0, Math.min(1.0, v));
    var c = v * s;
    var x = c * (1 - Math.abs((hh % 2) - 1));
    var m = v - c;
    var rgb = [
        [c, x, 0], [x, c, 0], [0, c, x],
        [0, x, c], [x, 0, c], [c, 0, x]
    ][Math.floor(hh) % 6];
    return rgbToHex((rgb[0] + m) * 255, (rgb[1] + m) * 255, (rgb[2] + m) * 255);
}

function deriveCustomTheme(hex) {
    var c = parseHex(hex);
    var r = c.r / 255.0, g = c.g / 255.0, b = c.b / 255.0;
    var mx = Math.max(r, g, b), mn = Math.min(r, g, b);
    var d = mx - mn;
    var h = 0.0;
    if (d !== 0) {
        if (mx === r) h = 60 * (((g - b) / d) % 6);
        else if (mx === g) h = 60 * ((b - r) / d + 2);
        else h = 60 * ((r - g) / d + 4);
    }
    if (h < 0) h += 360;
    var s = mx === 0 ? 0.0 : d / mx;
    var v = mx;
    return {
        glow: hsvToHex(h, s, v),
        edge: hsvToHex(h, Math.min(1.0, s * 1.08 + 0.08), v * 0.80),
        arc:  hsvToHex(h, s * 0.25, 1.0)
    };
}

function resolveTheme(themeKey, customHex) {
    if (themeKey === "custom") {
        return deriveCustomTheme(customHex);
    }
    for (var i = 0; i < PRESETS.length; i++) {
        if (PRESETS[i].key === themeKey) {
            return {
                glow: PRESETS[i].glow,
                edge: PRESETS[i].edge,
                arc:  PRESETS[i].arc
            };
        }
    }
    return { glow: PRESETS[0].glow, edge: PRESETS[0].edge, arc: PRESETS[0].arc };
}
