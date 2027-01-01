import Foundation

/// Turns what was typed into numbers. Accepts the decimal separator and the
/// digits of the phone's region, because the iPhone keypad types those.
enum InputParser {
    static func cents(from text: String, decimalSeparator: String = Locale.current.decimalSeparator ?? ".") throws -> Int {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw TipError.missingTips }
        if let currency = Currency.allCases.first(where: { text.contains($0.symbol) }) {
            throw TipError.currencySign(currency.symbol)
        }
        let normalized = asciiDigits(text).replacingOccurrences(of: decimalSeparator, with: ".")
        guard normalized.contains(where: \.isNumber),
              normalized.allSatisfy({ $0.isNumber || $0 == "." }),
              let amount = Double(normalized)
        else { throw TipError.invalidNumber }
        guard amount <= Double(TipCalculator.maximumCents) / 100 else { throw TipError.invalidTipAmount }
        return Int((amount * 100).rounded())
    }

    /// The opposite of cents(from:), without zeros nobody typed. 250 becomes 2.5.
    static func text(fromHundredths value: Int, decimalSeparator: String = Locale.current.decimalSeparator ?? ".") -> String {
        let whole = "\(value / 100)"
        let rest = value % 100

        if rest == 0 { return whole }
        if rest % 10 == 0 { return whole + decimalSeparator + "\(rest / 10)" }
        return whole + decimalSeparator + (rest < 10 ? "0" : "") + "\(rest)"
    }

    /// An empty box counts as zero.
    static func wholeNumber(from text: String) throws -> Int {
        let normalized = asciiDigits(text)
        if normalized.isEmpty { return 0 }
        guard let number = Int(normalized) else { throw TipError.invalidWorkingTime }
        return number
    }

    /// Reads the hours box. For 7.5 it explains how to type 7 hours and 30 minutes.
    static func hours(from text: String) throws -> Int {
        let normalized = asciiDigits(text).replacingOccurrences(of: ",", with: ".")

        if normalized.contains("."),
           normalized.allSatisfy({ $0.isNumber || $0 == "." }),
           let decimal = Double(normalized), decimal <= 24 {
            let totalMinutes = Int((decimal * 60).rounded())
            throw TipError.decimalHours(
                typed: text.trimmingCharacters(in: .whitespacesAndNewlines),
                hours: totalMinutes / 60,
                minutes: totalMinutes % 60
            )
        }

        return try wholeNumber(from: text)
    }

    /// Keeps the letters of any language, spaces, and the marks real names use,
    /// like O'Brien, Anne-Marie and J.R. A name starts with a letter, a mark must
    /// follow a letter, and spaces can't repeat, so "...." is never a name.
    static func nameOnly(_ text: String) -> String {
        var name = ""

        for character in text {
            let followsLetter = name.last.map(isLetter) ?? false
            let followsMark = name.last.map(isNameMark) ?? false

            if isLetter(character)
                || (isNameMark(character) && followsLetter)
                || (character == " " && (followsLetter || followsMark)) {
                name.append(character)
            }
        }

        return name
    }

    private static func isNameMark(_ character: Character) -> Bool {
        "-'’.".contains(character)
    }

    // Character.isLetter also accepts symbols like 🅰, so check the letter set instead.
    private static func isLetter(_ character: Character) -> Bool {
        character.unicodeScalars.first.map(CharacterSet.letters.contains) ?? false
    }

    private static func asciiDigits(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .map { character in character.wholeNumberValue.map(String.init) ?? String(character) }
            .joined()
    }
}
