import SwiftUI

enum Brand {
    static let night = Color(hex: "#101A2B")
    static let glucose = Color(hex: "#C6F135")
    static let ember = Color(hex: "#FF6A3D")
    static let tarmac = Color(hex: "#2B3A55")
    static let bone = Color(hex: "#F4F1EA")
    static let mutedDark = Color(hex: "#A3B0C4")
    static let mutedLight = Color(hex: "#5B6880")
    static let iconLight = Color(hex: "#E7E2D6")
    static let lineDark = Color(hex: "#3C4D6C")
    static let lineLight = Color(hex: "#E1DCCF")
    static let noteDark = Color(hex: "#182640")
    static let noteTextDark = Color(hex: "#C9D2E0")
    static let stage = Color(hex: "#0A1220")
    static let chipBase = Color(hex: "#4DA3FF")
    static let chipThreshold = Color(hex: "#FFC845")
    static let chipVo2 = Color(hex: "#D96CFF")
    static let chipRecovery = Color(hex: "#3DDC97")
    static let chipAnaerobic = Color(hex: "#FF8FB1")
    static let symptomNone = Color(hex: "#3DDC97")
    static let symptomMild = Color(hex: "#C6F135")
    static let symptomModerate = Color(hex: "#FFC845")
    static let symptomSevere = Color(hex: "#FF6A3D")
    static let cardRadius: CGFloat = 20
    static let controlRadius: CGFloat = 14
    static let buttonRadius: CGFloat = 27
}

struct Palette {
    var bg: Color
    var card: Color
    var text: Color
    var muted: Color
    var accent: Color
    var icon: Color
    var line: Color
    var note: Color
    var noteText: Color
    var scheme: ColorScheme

    static func resolve(theme: ThemeChoice, system: ColorScheme) -> Palette {
        let light = theme == .light || (theme == .system && system == .light)
        if light {
            return Palette(
                bg: Brand.bone,
                card: .white,
                text: Brand.night,
                muted: Brand.mutedLight,
                accent: Brand.night,
                icon: Brand.iconLight,
                line: Brand.lineLight,
                note: .white,
                noteText: Brand.mutedLight,
                scheme: .light
            )
        }
        return Palette(
            bg: Brand.night,
            card: Brand.tarmac,
            text: Brand.bone,
            muted: Brand.mutedDark,
            accent: Brand.glucose,
            icon: Brand.bone,
            line: Brand.lineDark,
            note: Brand.noteDark,
            noteText: Brand.noteTextDark,
            scheme: .dark
        )
    }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.resolve(theme: .dark, system: .dark)
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension Color {
    init(hex: String) {
        let body = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: body).scanHexInt64(&value)
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Typeface {
    static func display(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        .custom("Bricolage Grotesque", size: size).weight(weight)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("DM Sans", size: size).weight(weight)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .custom("JetBrains Mono", size: size).weight(weight)
    }
}

func chipColor(_ type: String?) -> Color {
    switch type {
    case "BASE": return Brand.chipBase
    case "THRESHOLD": return Brand.chipThreshold
    case "VO2MAX": return Brand.chipVo2
    case "ANAEROBIC": return Brand.chipAnaerobic
    case "RECOVERY": return Brand.chipRecovery
    default: return Brand.mutedDark
    }
}

func symptomColor(_ value: String?) -> Color {
    switch value {
    case "MILD": return Brand.symptomMild
    case "MODERATE": return Brand.symptomModerate
    case "SEVERE": return Brand.symptomSevere
    default: return Brand.symptomNone
    }
}
