import Foundation

// Web pages and addresses the app links to. Apple requires the privacy policy link.
enum AppLinks {
    static let privacyPolicy = URL(string: "https://paulrotsenp.github.io/tippool-support/privacy.html")!

    // Apple's standard license, which covers every app that doesn't write its own.
    static let termsOfUse = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    static let supportEmail = "rosela.tippool@gmail.com"
    static let supportMessage = URL(string: "mailto:\(supportEmail)?subject=TipSera%20support")!

    // The number App Store Connect gives the app. Settings shows Rate and Share once it is filled in.
    static let appStoreID: String? = nil

    static var appStorePage: URL? {
        appStoreID.flatMap { URL(string: "https://apps.apple.com/app/id\($0)") }
    }

    static var writeReview: URL? {
        appStoreID.flatMap { URL(string: "https://apps.apple.com/app/id\($0)?action=write-review") }
    }
}
