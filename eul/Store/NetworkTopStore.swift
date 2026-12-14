//
//  NetworkTopStore.swift
//  eul
//
//  Created by Gao Sun on 2020/10/17.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import AppKit
import Combine

class NetworkTopStore: ObservableObject {
    struct ProcessNetworkUsage: ProcessUsage {
        let pid: Int
        let command: String
        let value: NetworkRate
        let runningApp: NSRunningApplication?
    }

    private var timer: AnyCancellable?
    private var command: RankingCommand?
    private var session = 0
    private var previous = [Int: NetworkSample]()
    @Published private(set) var processes: [ProcessNetworkUsage] = []

    init() {
        let preference = SharedStore.preference
        let intervals = SharedStore.rankingInterval(.Network, enabled: preference.$showNetworkTopActivities,
                                                    rate: preference.$networkRefreshRate)
        timer = RefreshScheduler.schedule(intervals.handleEvents(receiveOutput: { [weak self] _ in self?.stop() })) { [weak self] in
            self?.refresh()
        }
    }

    private func stop() {
        session += 1
        command = nil
        previous.removeAll()
        processes = []
    }

    private func refresh() {
        guard command == nil else { return }
        command = RankingCommand("/usr/bin/nettop", ["-L", "1", "-n", "-P", "-x", "-J", "bytes_in,bytes_out"]) { [weak self, session, previous] output in
            let sample = NetworkActivity.parse(output, at: ProcessInfo.processInfo.systemUptime)
            let top = NetworkActivity.top(sample, since: previous).map { row in
                (row.pid, RankingCommand.path(pid: row.pid) ?? row.name, row.rate)
            }
            DispatchQueue.main.async {
                guard let self = self, self.session == session else { return }
                self.command = nil
                self.previous = sample
                self.processes = top.map { pid, name, rate in
                    ProcessNetworkUsage(pid: pid, command: name, value: rate, runningApp: NSRunningApplication(processIdentifier: pid_t(pid)))
                }
            }
        }
    }
}
