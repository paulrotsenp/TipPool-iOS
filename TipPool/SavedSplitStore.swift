//
//  SavedSplitStore.swift
//  TipPool
//
//  Created by Paul Rotsen Piandong on 12/29/26.
//

import Foundation

class SavedSplitStore{
    var savedSplits: [SavedSplit] = []
    
    func add(result: TipDistribution){
        // Create a new saved split
        let newSplit = SavedSplit(id: UUID(), date: Date(), result: result)
        
        savedSplits.insert(newSplit, at: 0)
    }
}
