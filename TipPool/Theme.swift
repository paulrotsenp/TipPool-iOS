import SwiftUI

enum Theme {
    static let primaryGreen = Color(light: 0x0F6B3A, dark: 0x5FCB8C)
    static let darkGreen = Color(light: 0x003C22, dark: 0xDDF3E6)
    static let selectedGreen = Color(hex: 0x15803A)
    static let lightGreen = Color(light: 0xDFF2E0, dark: 0x1B3D2B)
    static let barGreen = Color(light: 0xCBE1D2, dark: 0x2A4335)
    static let background = Color(light: 0xF3F5F3, dark: 0x0C1410)
    static let card = Color(light: 0xFFFFFF, dark: 0x18231D)
    static let primaryText = Color(light: 0x071B11, dark: 0xF0F5F2)
    static let secondaryText = Color(light: 0x5A6A61, dark: 0xA5B5AC)
    static let deleteRed = Color(light: 0xC4262A, dark: 0xFF7373)
    static let border = Color(light: 0xDCE5DF, dark: 0x2E3D35)
    static let paleText = Color(hex: 0xD6E8DD)

    static let greenGradient = LinearGradient(
        colors: [Color(hex: 0x07673A), Color(hex: 0x05331F)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension Color {
    /// A color that changes with light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }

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
            .shadow(color: .black.opacity(0.05), radius: 3, y: 2)
    }

    /// The dark green card at the top of both screens.
    func greenCard() -> some View {
        self
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(Theme.greenGradient, in: RoundedRectangle(cornerRadius: 18))
    }

    func inputBox() -> some View {
        self
            .foregroundStyle(Theme.primaryText)
            .padding(12)
            .frame(minHeight: 48)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
    }

    /// Keeps scrolled content from showing through the title.
    func solidTitleBar() -> some View {
        self
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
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

    /// Asks before clearing everything on the screen.
    func clearAlert(isPresented: Binding<Bool>, onClear: @escaping () -> Void) -> some View {
        alert("Clear everything?", isPresented: isPresented) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive, action: onClear)
        } message: {
            Text("This clears the tips, sales, names and hours. Your saved splits, saved names and My Tips stay.")
        }
    }
}

/// The large buttons that fill the width of the screen.
struct WideButtonStyle: ButtonStyle {
    enum Look {
        case filled, outlined, dashed
    }

    let look: Look
    private let shape = RoundedRectangle(cornerRadius: 16)

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(look == .filled ? .white : Theme.darkGreen)
            .background { background }
            .contentShape(shape)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }

    @ViewBuilder
    private var background: some View {
        switch look {
        case .filled:
            shape.fill(Theme.greenGradient)
        case .outlined:
            shape.fill(Theme.card)
            shape.stroke(Theme.primaryGreen, lineWidth: 1)
        case .dashed:
            shape.stroke(Theme.primaryGreen.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        }
    }
}

extension ButtonStyle where Self == WideButtonStyle {
    static var filledAction: WideButtonStyle { WideButtonStyle(look: .filled) }
    static var outlinedAction: WideButtonStyle { WideButtonStyle(look: .outlined) }
    static var dashedAction: WideButtonStyle { WideButtonStyle(look: .dashed) }
}
