//
//  WidgetNotAvailbleView.swift
//  eul
//
//  Created by Gao Sun on 2020/11/6.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import SwiftUI

public struct WidgetNotAvailbleView: View {
    public init(text: String = "N/A") {
        self.text = text
    }

    public var text = "N/A"

    public var body: some View {
        Text(text)
            .inlineSection()
            .multilineTextAlignment(.center)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.controlBackground.opacity(0.98))
    }
}

public struct WidgetDataView<Sample: SharedWidgetEntry, Content: View>: View {
    let snapshot: WidgetSnapshot<Sample>
    let content: (Sample) -> Content

    public init(_ snapshot: WidgetSnapshot<Sample>, @ViewBuilder content: @escaping (Sample) -> Content) {
        self.snapshot = snapshot
        self.content = content
    }

    public var body: some View {
        if let sample = snapshot.sample {
            switch snapshot.status {
            case .fresh, .stale:
                let stale = snapshot.status == .stale
                content(sample)
                    .opacity(stale ? 0.65 : 1)
                    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                    .overlay(alignment: .bottom) {
                        if stale {
                            HStack(spacing: 3) {
                                Image(systemName: "clock")
                                Text(sample.date, style: .time)
                            }
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                            .padding(.bottom, 3)
                        }
                    }
            case .expired:
                WidgetNotAvailbleView(text: NSLocalizedString("widget.expired", value: "eul data has expired", comment: ""))
            case .unavailable, .waiting:
                WidgetNotAvailbleView(text: NSLocalizedString("widget.not_available", comment: ""))
            }
        } else {
            WidgetNotAvailbleView(text: NSLocalizedString("widget.waiting", value: "Waiting for eul data…", comment: ""))
        }
    }
}
