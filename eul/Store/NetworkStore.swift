//
//  NetworkStore.swift
//  eul
//
//  Created by Gao Sun on 2020/8/9.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Combine
import Foundation
import SharedLibrary

class NetworkStore: ObservableObject {
    private(set) var history: [NetworkRate] = []
    private var previous: NetworkSample?
    private var active = false
    private var reading = false
    private var generation = 0
    private var selection: AnyCancellable?

    let objectWillChange = ObservableObjectPublisher()
    private(set) var ports = [NetworkPort]()
    private var currentActivePort: NetworkPort?
    private(set) var inSpeed = "--"
    private(set) var outSpeed = "--"

    var autoPortDesscription: String {
        guard let currentActivePort = currentActivePort else {
            return "network.port.auto".localized()
        }

        return "\("network.port.auto".localized()) (\(currentActivePort.device))"
    }

    private func reset() {
        generation += 1
        reading = false
        previous = nil
        if inSpeed != "--" || outSpeed != "--" {
            objectWillChange.send()
            history.removeAll()
            inSpeed = "--"
            outSpeed = "--"
        }
    }

    func stop() {
        active = false
        reset()
        NetworkSampler.shared.invalidate()
    }

    func loadPorts() {
        guard !active else { return }
        NetworkSampler.shared.read(selected: nil) { [self, generation] _, services, auto in
            guard generation == self.generation, !active, services != ports || auto != currentActivePort else { return }
            objectWillChange.send()
            ports = services
            currentActivePort = auto
        }
    }

    func refresh() {
        active = true
        guard !reading else { return }
        reading = true
        let selected = SharedStore.componentConfig[.Network].networkPortSelection.nilIfEmpty
        NetworkSampler.shared.read(selected: selected) { [self, generation] sample, services, active in
            guard generation == self.generation else { return }
            reading = false
            let next = sample?.rate(since: previous)
            previous = sample
            let download = next.map { ByteUnit($0.download).readable + "/s" } ?? "--"
            let upload = next.map { ByteUnit($0.upload).readable + "/s" } ?? "--"
            // Reuse the existing rate sample; never join histories across port changes.
            let points = next.map { Array((history + [$0]).suffix(22)) } ?? []
            if services != ports || active != currentActivePort || download != inSpeed || upload != outSpeed ||
                (SharedStore.ui.menuOpened && points != history)
            {
                objectWillChange.send()
                ports = services
                currentActivePort = active
                inSpeed = download
                outSpeed = upload
            }
            history = points
            if let next = next {
                WidgetUpdates.shared.publish(NetworkEntry(inSpeedInByte: next.download, outSpeedInByte: next.upload))
            } else {
                WidgetUpdates.shared.publish(NetworkEntry(outdated: true))
            }
        }
    }

    init() {
        selection = SharedStore.componentConfig.$configDict
            .map { $0[.Network].networkPortSelection }
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] _ in
                guard self?.active == true else { return }
                self?.reset()
                DispatchQueue.main.async {
                    if self?.active == true { self?.refresh() }
                }
            }
    }
}
