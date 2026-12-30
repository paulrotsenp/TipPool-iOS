import Foundation

/// Turns what was typed into numbers. Accepts the decimal separator and the
/// digits of the phone's region, because the iPhone keypad types those.
enum InputParser {
    static func cents(from text: String, decimalSeparator: String = Locale.current.decimalSeparator ?? ".") throws -> Int {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw TipError.missingTips }
        guard !text.contains("$") else { throw TipError.dollarSign }
        let normalized = asciiDigits(text).replacingOccurrences(of: decimalSeparator, with: ".")
        guard normalized.contains(where: \.isNumber),
              normalized.allSatisfy({ $0.isNumber || $0 == "." }),
              let amount = Double(normalized)
        else { throw TipError.invalidNumber }
        guard amount <= Double(TipCalculator.maximumCents) / 100 else { throw TipError.invalidTipAmount }
        return Int((amount * 100).rounded())
    }

    /// An empty box counts as zero.
    static func wholeNumber(from text: String) throws -> Int {
        let normalized = asciiDigits(text)
        if normalized.isEmpty { return 0 }
        guard let number = Int(normalized) else { throw TipError.invalidWorkingTime }
        return number
    }

    private static func asciiDigits(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .map { character in character.wholeNumberValue.map(String.init) ?? String(character) }
            .joined()
    }
}
