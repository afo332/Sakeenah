import Foundation

/// Pure Swift Arabic diacritic stripping and search normalization utilities.
enum ArabicTextHelper {
    /// Removes Arabic diacritics (تشكيل), Quranic annotation marks, and tatweel while keeping letters intact.
    static func stripTashkeel(_ input: String) -> String {
        let filteredScalars = input.unicodeScalars.filter { scalar in
            let v = scalar.value
            // Harakat, shadda, sukun, tanween (064B..065F), superscript alef (0670), Quranic marks (06D6..06ED), tatweel (0640)
            if (0x064B...0x065F).contains(v) { return false }
            if v == 0x0670 || v == 0x0640 { return false }
            if v != 0x06DD && (0x06D6...0x06ED).contains(v) { return false }
            return true
        }
        return String(String.UnicodeScalarView(filteredScalars))
    }

    /// Returns either vocalized or plain Arabic text according to the user's preference.
    static func displayText(_ input: String, showTashkeel: Bool) -> String {
        showTashkeel ? input : stripTashkeel(input)
    }

    /// Normalizes Arabic text for forgiving, diacritic-insensitive search matching.
    static func normalizeForSearch(_ input: String) -> String {
        let stripped = stripTashkeel(input).lowercased()
        var result = ""
        result.reserveCapacity(stripped.count)
        for char in stripped {
            switch char {
            case "أ", "إ", "آ", "ٱ":
                result.append("ا")
            case "ى":
                result.append("ي")
            case "ة":
                result.append("ه")
            default:
                result.append(char)
            }
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
