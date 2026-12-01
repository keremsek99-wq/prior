import Foundation

/// Turkish number formatting used across the app. Kept locale-independent on purpose
/// so results are identical on every device and in tests.
public enum Format {
    /// 9104 -> "9.104"
    public static func grouped(_ value: Int) -> String {
        let digits = String(abs(value))
        var out = ""
        for (index, character) in digits.enumerated() {
            if index > 0 && (digits.count - index) % 3 == 0 { out.append(".") }
            out.append(character)
        }
        return value < 0 ? "\u{2212}" + out : out
    }

    /// 4.0 -> "4", 4.5 -> "4,5"
    public static func decimal(_ value: Double) -> String {
        let tenths = Int((value * 10).rounded())
        let whole = tenths / 10
        let fraction = abs(tenths % 10)
        return fraction == 0 ? grouped(whole) : "\(grouped(whole)),\(fraction)"
    }

    /// 85 -> "%85"
    public static func percent(_ value: Int) -> String { "%\(value)" }

    /// 64 -> "+64", -224 -> "−224" (real minus sign), 0 -> "0"
    public static func signed(_ value: Int) -> String {
        if value > 0 { return "+" + grouped(value) }
        return grouped(value)
    }
}
