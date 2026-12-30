import SwiftUI

enum Theme {
    static let primaryGreen = Color(hex: 0x145C43)
    static let darkGreen = Color(hex: 0x153D2C)
    static let lightGreen = Color(hex: 0xE2F0E8)
    static let background = Color(hex: 0xF3F6F4)
    static let card = Color.white
    static let primaryText = Color(hex: 0x182820)
    static let secondaryText = Color(hex: 0x66756D)
    static let deleteRed = Color(hex: 0xC94A4A)
    static let border = Color(hex: 0xDCE5DF)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }

    /// A pop-up with one message and an OK button.
    func messageAlert(_ message: Binding<String?>, isActive: Bool = true) -> some View {
        alert(
            message.wrappedValue ?? "",
            isPresented: Binding(
                get: { isActive && message.wrappedValue != nil },
                set: { if !$0 { message.wrappedValue = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        }
    }

    func inputBox(padding: CGFloat = 12) -> some View {
        self
            .foregroundStyle(Theme.primaryText)
            .padding(padding)
            .frame(minHeight: 48)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
    }
}

struct FilledButtonStyle: ButtonStyle {
    let background: Color
    let foreground: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.bold())
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

extension ButtonStyle where Self == FilledButtonStyle {
    static var primaryAction: FilledButtonStyle {
        FilledButtonStyle(background: Theme.primaryGreen, foreground: .white)
    }

    static var secondaryAction: FilledButtonStyle {
        FilledButtonStyle(background: Theme.lightGreen, foreground: Theme.primaryGreen)
    }

    static var deleteAction: FilledButtonStyle {
        FilledButtonStyle(background: Theme.deleteRed, foreground: .white)
    }
}
