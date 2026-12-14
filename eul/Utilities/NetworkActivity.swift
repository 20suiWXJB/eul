import Foundation

extension NetworkRate: CustomStringConvertible {
    var description: String { "↓\(download) ↑\(upload)" }
    var total: Double { download + upload }
}

enum NetworkActivity {
    static func parse(_ output: String, at time: TimeInterval) -> [Int: NetworkSample] {
        let rows = output.split(whereSeparator: \.isNewline)
        guard let header = rows.first else { return [:] }
        let columns = header.lowercased().split(separator: ",", omittingEmptySubsequences: false)
        guard let incoming = columns.firstIndex(of: "bytes_in"), let outgoing = columns.firstIndex(of: "bytes_out") else { return [:] }
        var samples = [Int: NetworkSample]()
        for row in rows.dropFirst() {
            let fields = row.split(separator: ",", omittingEmptySubsequences: false)
            guard fields.count > max(incoming, outgoing), let dot = fields[0].lastIndex(of: "."),
                  let pid = Int32(fields[0][fields[0].index(after: dot)...]), pid > 0,
                  let received = UInt64(fields[incoming]), let sent = UInt64(fields[outgoing]) else { continue }
            samples[Int(pid)] = NetworkSample(source: String(fields[0][..<dot]), inBytes: received, outBytes: sent, time: time)
        }
        return samples
    }

    static func top(_ current: [Int: NetworkSample], since previous: [Int: NetworkSample]) -> [(pid: Int, name: String, rate: NetworkRate)] {
        let rows = current.compactMap { pid, sample -> (pid: Int, name: String, rate: NetworkRate)? in
            guard let rate = sample.rate(since: previous[pid]), rate.total >= 100 else { return nil }
            return (pid, sample.source, rate)
        }
        return Array(rows.sorted { $0.rate.total > $1.rate.total }.prefix(3))
    }
}
