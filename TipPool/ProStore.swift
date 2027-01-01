import Observation
import StoreKit

/// Knows whether TipSera Pro is paid for. Apple keeps the purchase, the app only asks.
@MainActor
@Observable
final class ProStore {
    static let productID = "com.rotsen.tippool.pro.monthly"

    private(set) var isPro = false

    /// Checks now, then again after every purchase, renewal or refund.
    func watch() async {
        await refresh()

        for await update in Transaction.updates {
            if case .verified(let transaction) = update {
                await transaction.finish()
            }
            await refresh()
        }
    }

    func refresh() async {
        #if DEBUG
        // Lets the tests open the Pro screens without a purchase.
        if ProcessInfo.processInfo.arguments.contains("-unlockPro") {
            isPro = true
            return
        }
        #endif

        var isPaid = false

        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement, transaction.productID == ProStore.productID {
                isPaid = true
            }
        }

        isPro = isPaid
    }
}
