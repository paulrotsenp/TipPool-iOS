import UIKit

/// Makes the files of the tip report.
enum TipReportFiles {
    /// The report can't know about tips that were never entered.
    static let note = "These are the tips recorded in TipSera. Cash tips nobody entered aren't included."

    /// A spreadsheet that Excel, Numbers and Google Sheets can open.
    static func spreadsheet(_ reports: [TipReport]) -> String {
        var lines = ["Name,Shifts,Hours,Tips recorded,Currency"]

        for report in reports {
            for row in report.rows {
                lines.append("\"\(row.name)\",\(row.shifts),\(decimal(row.minutes * 100 / 60)),\(decimal(row.cents)),\(report.currency.rawValue)")
            }
        }

        return lines.joined(separator: "\r\n") + "\r\n"
    }

    static func pdf(_ reports: [TipReport], title: String) -> Data {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
        let bottom = page.height - 60

        return UIGraphicsPDFRenderer(bounds: page).pdfData { context in
            var y: CGFloat = 0

            func startPage() {
                context.beginPage()
                draw("TipSera Tip Report", at: 50, 50, size: 20, isBold: true)
                draw(title, at: 50, 78, size: 12)
                draw(note, at: 50, 98, size: 10)
                y = 128
            }

            func drawRow(_ cells: [String], isBold: Bool = false) {
                if y > bottom { startPage() }
                draw(cells[0], at: 50, y, size: 12, isBold: isBold, width: 230)
                for (index, cell) in cells.dropFirst().enumerated() {
                    draw(cell, at: 290 + CGFloat(index) * 92, y, size: 12, isBold: isBold, width: 86, isRight: true)
                }
                y += 22
            }

            startPage()
            for report in reports {
                drawRow(["Name", "Shifts", "Hours", "Tips (\(report.currency.rawValue))"], isBold: true)
                for row in report.rows {
                    drawRow([row.name, "\(row.shifts)", time(row.minutes), ResultFormatter.money(row.cents, report.currency)])
                }
                drawRow(["Total", "", time(report.totalMinutes), ResultFormatter.money(report.totalCents, report.currency)], isBold: true)
                y += 22
            }
        }
    }

    /// Saves both files where the share sheet can read them.
    static func write(_ reports: [TipReport], title: String, name: String) throws -> (pdf: URL, spreadsheet: URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "TipReport")
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let pdfURL = folder.appending(path: name + ".pdf")
        let spreadsheetURL = folder.appending(path: name + ".csv")
        try pdf(reports, title: title).write(to: pdfURL)
        // The first character tells Excel that names can have accents.
        try Data(("\u{FEFF}" + spreadsheet(reports)).utf8).write(to: spreadsheetURL)
        return (pdfURL, spreadsheetURL)
    }

    private static func time(_ minutes: Int) -> String {
        ResultFormatter.time(hours: minutes / 60, minutes: minutes % 60)
    }

    /// 1250 becomes 12.50. A spreadsheet needs plain numbers.
    private static func decimal(_ hundredths: Int) -> String {
        let rest = hundredths % 100
        return "\(hundredths / 100)." + (rest < 10 ? "0\(rest)" : "\(rest)")
    }

    private static func draw(_ text: String, at x: CGFloat, _ y: CGFloat, size: CGFloat, isBold: Bool = false, width: CGFloat = 512, isRight: Bool = false) {
        let style = NSMutableParagraphStyle()
        style.alignment = isRight ? .right : .left
        style.lineBreakMode = .byTruncatingTail

        text.draw(in: CGRect(x: x, y: y, width: width, height: size * 1.5), withAttributes: [
            .font: UIFont.systemFont(ofSize: size, weight: isBold ? .bold : .regular),
            .foregroundColor: UIColor.black,
            .paragraphStyle: style,
        ])
    }
}
