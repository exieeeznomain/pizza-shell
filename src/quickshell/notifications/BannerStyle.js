.pragma library

// Unknown and legacy styles use the standard banner without rewriting user data.
function resolve(value) {
    return value === "compact" || value === "detailed" ? value : "banner";
}

function radius(style) {
    return style === "compact" ? 12 : style === "detailed" ? 19 : 16;
}

function surface(light) {
    return light ? "#fafafd" : "#303035";
}
