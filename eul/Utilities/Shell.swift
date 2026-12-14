//
//  Shell.swift
//  eul
//
//  Created by Gao Sun on 2020/8/9.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Foundation

// https://stackoverflow.com/questions/26971240/how-do-i-run-an-terminal-command-in-a-swift-script-e-g-xcodebuild
@discardableResult
func shellData(_ args: [String]) -> Data? {
    let task = Process()
    let pipe = Pipe()
    let error = Pipe()

    Print("shell with", args)

    task.standardOutput = pipe
    task.standardError = error
    task.executableURL = URL(fileURLWithPath: "/bin/bash")
    task.arguments = ["-c"] + args

    var environment = ProcessInfo.processInfo.environment
    environment["LC_ALL"] = "en_US.UTF-8"
    task.environment = environment

    do {
        try task.run()
    } catch {
        print("⚠️ shell executed with error", error)
    }

    let data = pipe.fileHandleForReading.readDataToEndOfFile()

    task.waitUntilExit()

    if task.terminationStatus != 0 {
        return nil
    }

    return data
}

@discardableResult
func shell(_ args: String...) -> String? {
    guard let data = shellData(args) else {
        return nil
    }

    return String(data: data, encoding: .utf8)
}

// Serialize launch and cancellation so closing the menu during launch cannot orphan a process.
final class RankingCommand {
    private static let control = DispatchQueue(label: "eul.rankings.control", qos: .userInitiated)
    private let task = Process()

    init(_ path: String, _ arguments: [String], streaming: Bool = false, onData: @escaping (String) -> Void) {
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        task.executableURL = URL(fileURLWithPath: path)
        task.arguments = arguments
        task.environment = ProcessInfo.processInfo.environment.merging(["LC_ALL": "en_US.UTF-8"]) { _, new in new }
        Self.control.async { [task] in
            do {
                try task.run()
            } catch {
                onData("")
                return
            }
            DispatchQueue.global(qos: .userInitiated).async {
                let handle = pipe.fileHandleForReading
                if streaming {
                    var buffer = Data()
                    while true {
                        let data = handle.availableData
                        if data.isEmpty { break }
                        buffer.append(data)
                        if buffer.last == 10 {
                            onData(String(decoding: buffer, as: UTF8.self))
                            buffer.removeAll()
                        }
                    }
                } else {
                    let data = handle.readDataToEndOfFile()
                    task.waitUntilExit()
                    onData(task.terminationStatus == 0 ? String(decoding: data, as: UTF8.self) : "")
                }
            }
        }
    }

    deinit {
        Self.control.async { [task] in
            if task.isRunning { task.terminate() }
        }
    }

    static func path(pid: Int) -> String? {
        guard let id = Int32(exactly: pid), id > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        guard proc_pidpath(id, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        return String(cString: buffer)
    }
}
