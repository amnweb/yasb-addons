.pragma library
// How each kind of weather looks and is called. The pictures are in assets/weather.
function look(condition, code) {
    var night = /Night$/.test(String(condition || "")), kind = String(condition || "").replace(/(Day|Night)$/, "")
    switch (code) {
    case 0: return night ? "night" : "sunny"
    case 1: case 2: return night ? "partly-night" : "partly-day"
    case 3: return "cloudy"
    case 45: case 48: return "fog"
    case 51: case 53: case 55: return "drizzle"
    case 56: case 57: case 66: case 67: return "sleet"
    case 61: case 63: return "rain"
    case 65: case 82: return "heavy-rain"
    case 80: case 81: return night ? "showers-night" : "showers-day"
    case 71: case 73: case 75: case 77: case 85: case 86: return "snow"
    case 95: return "storm"
    case 96: case 99: return "hail"
    }
    // Without a code there is only the kind YASB gives
    return kind === "sunny" ? "sunny" : kind === "clear" ? "night" : kind === "foggy" ? "fog" : kind === "drizzle" ? "drizzle" : kind === "rainy" ? "rain"
        : kind === "snowy" ? "snow" : kind === "thunderstorm" ? "storm" : kind === "cloudy" ? (night ? "partly-night" : "partly-day") : "cloudy"
}
function name(code) {
    switch (code) {
    case 0: return "Clear sky"
    case 1: return "Mostly clear"
    case 2: return "Partly cloudy"
    case 3: return "Overcast"
    case 45: case 48: return "Fog"
    case 51: case 53: case 55: return "Drizzle"
    case 56: case 57: case 66: case 67: return "Freezing rain"
    case 61: case 63: return "Rain"
    case 65: case 82: return "Heavy rain"
    case 80: case 81: return "Showers"
    case 71: case 73: case 77: case 85: return "Snow"
    case 75: case 86: return "Heavy snow"
    case 95: return "Thunderstorm"
    case 96: case 99: return "Thunderstorm with hail"
    }
    return ""
}
// The same in one colour, from the font of the signs
function glyph(look) {
    switch (look) {
    case "sunny": return "\ue81a"
    case "night": return "\uef44"
    case "partly-day": return "\uf172"
    case "partly-night": return "\uf174"
    case "fog": return "\ue818"
    case "drizzle": case "rain": case "heavy-rain": case "showers-day": case "showers-night": return "\uf176"
    case "sleet": return "\uf60b"
    case "hail": return "\uf67f"
    case "snow": return "\ue2cd"
    case "storm": return "\uebdb"
    }
    return "\ue2bd"
}
