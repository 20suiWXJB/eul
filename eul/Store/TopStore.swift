//
//  TopStore.swift
//  eul
//
//  Created by Jevon Mao on 1/22/21.
//  Copyright © 2021 Gao Sun. All rights reserved.
//

import Combine
import SwiftUI
import SystemKit

// TO-DO: extract store logic

// MARK: Instance

class TopStore: ObservableObject {
    private var memorySizeMB = System.physicalMemory() * 1000
    private var ramTask: RankingCommand?
    private var cpuTask: RankingCommand?
    private var ramSnapshot: RankingCommand?
    private var cpuSnapshot: RankingCommand?
    private var cpuActiveCancellable: AnyCancellable?
    private var ramActiveCancellable: AnyCancellable?
    private var cpuFirstLoaded = false
    private var cpuSession = 0
    private var ramSession = 0

    @Published var cpuDataAvailable = false
    @Published var ramDataAvailable = false
    @Published var cpuTopProcesses: [ProcessCpuUsage] = []
    @Published var ramTopProcesses: [RamUsage] = []

    private func updateRAM(_ interval: Int?) {
        ramTask = nil
        ramSnapshot = nil
        ramSession += 1
        guard let interval = interval else { return }
        let session = ramSession
        ramDataAvailable = false
        ramTopProcesses = []

        // MARK: Parsing command for RAM top processes

        ramTask = parseTerminalCommand(["-l", "0", "-n", "6", "-stats", "pid,command,rsize", "-s", String(interval), "-orsize"]) { separatorIndex, rows, titleRow in
            if titleRow.contains("pid"), titleRow.contains("mem"), titleRow.contains("command") {
                let runningApps = NSWorkspace.shared.runningApplications
                let result: [RamUsage] = ((separatorIndex + 2)..<rows.count).compactMap { index in
                    let row = rows[index].split(separator: " ").map { String($0) }
                    guard row.count >= 2, let pid = Int(row[0]), let rawRamString = row.last, let ram = Double(rawRamString.filter("0123456789.".contains)), pid != 0 else {
                        return nil
                    }

                    let usage = 100 * (ram / self.memorySizeMB)

                    return RamUsage(
                        pid: pid,
                        command: RankingCommand.path(pid: pid) ?? row[1],
                        value: usage,
                        usageAmount: ram,
                        runningApp: runningApps.first(where: { $0.processIdentifier == pid })
                    )
                }
                DispatchQueue.main.async { [self] in
                    guard session == ramSession else { return }
                    ramTopProcesses = Array(result.prefix(5))
                    ramDataAvailable = true
                }
            }
        }

        prefetchRAMUsage(session: ramSession)
    }

    private func updateCPU(_ interval: Int?) {
        cpuTask = nil
        cpuSnapshot = nil
        cpuSession += 1
        guard let interval = interval else { return }
        let session = cpuSession
        cpuFirstLoaded = false
        cpuDataAvailable = false
        cpuTopProcesses = []

        // MARK: Parsing command for CPU top processes

        cpuTask = parseTerminalCommand(["-l", "0", "-u", "-n", "5", "-stats", "pid,cpu,command", "-s", String(interval)]) { separatorIndex, rows, titleRow in
            if titleRow.contains("pid"), titleRow.contains("cpu"), titleRow.contains("command") {
                let runningApps = NSWorkspace.shared.runningApplications
                let result: [ProcessCpuUsage] = ((separatorIndex + 2)..<rows.count).compactMap { index in
                    let row = rows[index].split(separator: " ").map { String($0) }
                    guard row.count >= 3, let pid = Int(row[0]), let cpu = Double(row[1]), cpu >= 0.1 else {
                        return nil
                    }
                    return ProcessCpuUsage(
                        pid: pid,
                        command: RankingCommand.path(pid: pid) ?? row[2],
                        value: cpu,
                        runningApp: runningApps.first(where: { $0.processIdentifier == pid })
                    )
                }

                Print("CPU top is updating")
                DispatchQueue.main.async { [self] in
                    guard session == cpuSession else { return }
                    // The first sample of `top -l 0` has invalid %CPU, so keep
                    // the prefetched snapshot until a real sample is available.
                    guard cpuFirstLoaded else {
                        cpuFirstLoaded = true
                        return
                    }
                    cpuTopProcesses = result
                    cpuDataAvailable = true
                }
            }
        }

        prefetchCPUUsage(session: cpuSession)
    }

    init() {
        let preference = SharedStore.preference
        cpuActiveCancellable = SharedStore.rankingInterval(.CPU, enabled: preference.$showCPUTopActivities, rate: preference.$smcRefreshRate)
            .sink { [weak self] in self?.updateCPU($0) }
        ramActiveCancellable = SharedStore.rankingInterval(.Memory, enabled: preference.$showRAMTopActivities, rate: preference.$smcRefreshRate)
            .sink { [weak self] in self?.updateRAM($0) }
    }
}

// MARK: Private Methods

extension TopStore {
    private func parseTerminalCommand(_ arguments: [String], completion: @escaping (Int, [String], String) -> Void) -> RankingCommand {
        RankingCommand("/usr/bin/top", arguments, streaming: true) { string in
            let rows = string.split(separator: "\n", omittingEmptySubsequences: false).map { String($0) }
            guard let separatorIndex = rows.firstIndex(of: ""), rows.indices.contains(separatorIndex + 1) else { return }
            completion(separatorIndex, rows, rows[separatorIndex + 1].lowercased())
        }
    }

    /// Fills the CPU top list right away with a `ps` snapshot, since the first
    /// sample of `top -l 0` has invalid %CPU and arrives one refresh tick late.
    private func prefetchCPUUsage(session: Int) {
        cpuSnapshot = RankingCommand("/bin/ps", ["-Ao", "pid=,pcpu=,comm=", "-r"]) { [self] output in
            let runningApps = NSWorkspace.shared.runningApplications
            let result = output
                .split(separator: "\n")
                .compactMap { line -> ProcessCpuUsage? in
                    let row = line.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
                    guard row.count == 3, let pid = Int(row[0]), let cpu = Double(row[1]), pid != 0, cpu >= 0.1 else {
                        return nil
                    }
                    return ProcessCpuUsage(
                        pid: pid,
                        command: String(row[2]).trimmingCharacters(in: .whitespaces),
                        value: cpu,
                        runningApp: runningApps.first(where: { $0.processIdentifier == pid })
                    )
                }
                .sorted { $0.value > $1.value }
                .prefix(5)

            DispatchQueue.main.async { [self] in
                guard session == cpuSession, cpuTask != nil, !cpuDataAvailable, !result.isEmpty else {
                    return
                }
                cpuTopProcesses = Array(result)
                cpuDataAvailable = true
            }
        }
    }

    /// Fills the RAM top list right away with a `ps` snapshot to avoid showing
    /// the loading spinner while `top -l 0` completes its first cycle.
    private func prefetchRAMUsage(session: Int) {
        ramSnapshot = RankingCommand("/bin/ps", ["-Ao", "pid=,rss=,comm=", "-m"]) { [self] output in
            let runningApps = NSWorkspace.shared.runningApplications
            let result = output
                .split(separator: "\n")
                .compactMap { line -> RamUsage? in
                    let row = line.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
                    guard row.count == 3,
                          let pid = Int(row[0]),
                          let rssKB = Double(row[1]),
                          pid != 0, rssKB > 0
                    else { return nil }
                    let usageMB = rssKB / 1024.0
                    let value = 100 * (usageMB / memorySizeMB)
                    return RamUsage(
                        pid: pid,
                        command: String(row[2]).trimmingCharacters(in: .whitespaces),
                        value: value,
                        usageAmount: usageMB,
                        runningApp: runningApps.first(where: { $0.processIdentifier == pid })
                    )
                }
                .prefix(5)

            DispatchQueue.main.async { [self] in
                guard session == ramSession,
                      ramTask != nil,
                      !ramDataAvailable,
                      !result.isEmpty
                else { return }
                ramTopProcesses = Array(result)
                ramDataAvailable = true
            }
        }
    }
}
