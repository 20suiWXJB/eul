//
//  StandardProvider.swift
//  SharedLibrary
//
//  Created by Gao Sun on 2020/11/7.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import WidgetKit

@available(OSXApplicationExtension 11, *)
public protocol StandardProvider: TimelineProvider {
    associatedtype WidgetEntry: SharedWidgetEntry
}

@available(OSXApplicationExtension 11, *)
public extension StandardProvider {
    func placeholder(in _: Context) -> WidgetSnapshot<WidgetEntry> {
        let sample = WidgetEntry.sample
        return WidgetSnapshot(date: sample.date, sample: sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (WidgetSnapshot<WidgetEntry>) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
        } else {
            completion(WidgetSnapshot(date: Date(), sample: Container.get(WidgetEntry.self)))
        }
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<WidgetSnapshot<WidgetEntry>>) -> Void) {
        completion(makeTimeline(at: Date()))
    }

    internal func makeTimeline(at currentDate: Date) -> Timeline<WidgetSnapshot<WidgetEntry>> {
        let sample = Container.get(WidgetEntry.self)
        var entries = [WidgetSnapshot(date: currentDate, sample: sample)]
        if let sample = sample, !sample.outdated {
            for date in [sample.staleDate, sample.expirationDate] where date > currentDate {
                entries.append(WidgetSnapshot(date: date, sample: sample))
            }
        }
        return Timeline(entries: entries, policy: .after(currentDate.addingTimeInterval(15)))
    }
}
