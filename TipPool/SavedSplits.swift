//
//  SavedSplits.swift
//  TipPool
//
//  Created by Paul Rotsen Piandong on 12/28/26.
//
// Java Code
import Foundation
struct SavedSplit: Codable, Identifiable
{
    let id: UUID
    let date: Date
    let result: TipDistribution
    
    init(id: UUID, date: Date, result: TipDistribution){
        self.id = id
        self.date = date
        self.result = result
    }
}
