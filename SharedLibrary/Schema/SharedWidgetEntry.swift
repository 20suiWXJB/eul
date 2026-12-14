//
//  SharedWidgetEntry.swift
//  eul
//
//  Created by Gao Sun on 2020/11/7.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Foundation
import WidgetKit

@available(macOSApplicationExtension 11, *)
public protocol SharedWidgetEntry: SharedEntry, TimelineEntry {
    static var kind: String { get }
    static var sample: Self { get }

    var outdated: Bool { get }

    init(date: Date, outdated: Bool)
    init(outdated: Bool)
}

@available(macOSApplicationExtension 11, *)
public extension SharedWidgetEntry {
    init(outdated: Bool) {
        self.init(date: Date(), outdated: outdated)
    }

    var staleDate: Date { date.addingTimeInterval(60) }
    var expirationDate: Date { date.addingTimeInterval(300) }

    func status(at time: Date) -> WidgetDataStatus {
        if outdated { return .unavailable }
        if time >= expirationDate { return .expired }
        return time >= staleDate ? .stale : .fresh
    }
}

public enum WidgetDataStatus {
    case waiting, unavailable, fresh, stale, expired
}

// WidgetKit can render future entries in advance. Keep presentation time separate from sample time.
public struct WidgetSnapshot<Sample: SharedWidgetEntry>: TimelineEntry {
    public let date: Date
    public let sample: Sample?

    public var status: WidgetDataStatus {
        sample?.status(at: date) ?? .waiting
    }
}
