//
//  HistoryView.swift
//  TipPool
//
//  Created by Paul Rotsen Piandong on 12/29/26.
//

import SwiftUI

// Shows every saved split, newest first.
struct HistoryView: View {
    @Bindable var store: SavedSplitStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(store.savedSplits) { split in
                VStack(alignment: .leading, spacing: 6) {
                    Text(split.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.headline)

                    Text("Total: \(ResultFormatter.money(split.result.totalCents, split.result.currency))")
                        .font(.subheadline.bold())

                    // What bussers and others got before the split.
                    ForEach(split.result.tipOuts, id: \.self) { tipOut in
                        HStack {
                            Text("Tip out: \(tipOut.name)")
                            Spacer()
                            Text(ResultFormatter.money(tipOut.cents, split.result.currency))
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                        ForEach(tipOut.people, id: \.self) { person in
                            HStack {
                                Text(person.name)
                                Spacer()
                                Text(ResultFormatter.money(person.cents, split.result.currency))
                            }
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 14)
                        }
                    }

                    ForEach(split.result.payouts) { payout in
                        HStack {
                            Text(payout.employee.name)
                            Spacer()
                            Text(ResultFormatter.money(payout.cents, split.result.currency))
                        }
                        .font(.subheadline)
                    }
                }
                // Swipe left to delete a split.
                .swipeActions {
                    Button("Delete", role: .destructive) {
                        store.delete(split: split)
                    }
                }
            }
            .overlay {
                if store.savedSplits.isEmpty {
                    ContentUnavailableView("No saved splits yet", systemImage: "clock")
                }
            }
            .navigationTitle("Saved Splits")
            .messageAlert($store.errorMessage)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
