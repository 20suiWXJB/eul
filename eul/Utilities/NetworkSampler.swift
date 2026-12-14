import Foundation
import SystemConfiguration

struct NetworkPort: Identifiable, Equatable {
    let port: String?
    let device: String
    var id: String { device }
    var description: String { port.map { "\($0) (\(device))" } ?? device }
}

struct NetworkSample {
    let source: String
    let inBytes: UInt64
    let outBytes: UInt64
    let time: TimeInterval

    func rate(since previous: NetworkSample?) -> NetworkRate? {
        guard let previous = previous, source == previous.source, time > previous.time,
              inBytes >= previous.inBytes, outBytes >= previous.outBytes else { return nil }
        let elapsed = time - previous.time
        return NetworkRate(download: Double(inBytes - previous.inBytes) / elapsed,
                           upload: Double(outBytes - previous.outBytes) / elapsed)
    }
}

struct NetworkRate: Equatable {
    let download: Double
    let upload: Double
}

struct NetworkInterfaces {
    static let orderKey = "Setup:/Network/Global/IPv4"
    static let patterns = ["Setup:/Network/Service/[^/]+/Interface", "State:/Network/Interface/[^/]+/(Link|IPv4|IPv6)"]
    let ports: [NetworkPort]
    private let active: Set<String>

    init(_ values: [String: [String: Any]]) {
        let order = values[Self.orderKey]?["ServiceOrder"] as? [String] ?? []
        var seen = Set<String>()
        ports = order.compactMap { id in
            guard let service = values["Setup:/Network/Service/\(id)/Interface"],
                  service["HiddenConfiguration"] as? Bool != true,
                  let device = service["DeviceName"] as? String, seen.insert(device).inserted else { return nil }
            return NetworkPort(port: service["UserDefinedName"] as? String, device: device)
        }
        active = Set(ports.map(\.device).filter { device in
            let key = "State:/Network/Interface/\(device)"
            if let linked = values[key + "/Link"]?["Active"] as? Bool { return linked }
            return values[key + "/IPv4"] != nil || values[key + "/IPv6"] != nil
        })
    }

    var automatic: NetworkPort? { ports.first { active.contains($0.device) } }

    func selectedDevice(_ selected: String?) -> String? {
        guard let selected = selected else { return automatic?.device }
        return active.contains(selected) ? selected : nil
    }
}

final class NetworkSampler {
    static let shared = NetworkSampler()
    private let queue = DispatchQueue(label: "eul.network", qos: .utility)
    private let store: SCDynamicStore?
    private var interfaces: NetworkInterfaces?
    private let observing: Bool

    private init() {
        store = SCDynamicStoreCreate(nil, "eul.network" as CFString, { _, _, _ in
            NetworkSampler.shared.interfaces = nil
        }, nil)
        if let store = store {
            observing = SCDynamicStoreSetNotificationKeys(store, [NetworkInterfaces.orderKey] as CFArray, NetworkInterfaces.patterns as CFArray)
                && SCDynamicStoreSetDispatchQueue(store, queue)
        } else {
            observing = false
        }
    }

    func invalidate() {
        queue.async { self.interfaces = nil }
    }

    func read(selected: String?, completion: @escaping (NetworkSample?, [NetworkPort], NetworkPort?) -> Void) {
        queue.async { [self] in
            let current = interfaces ?? readInterfaces()
            let sample = current.selectedDevice(selected).flatMap(Self.counters)
            SamplingQueue.deliver { completion(sample, current.ports, current.automatic) }
        }
    }

    private func readInterfaces() -> NetworkInterfaces {
        let values = SCDynamicStoreCopyMultiple(store, [NetworkInterfaces.orderKey] as CFArray, NetworkInterfaces.patterns as CFArray)
        let current = NetworkInterfaces(values as? [String: [String: Any]] ?? [:])
        if observing, !current.ports.isEmpty { interfaces = current }
        return current
    }

    // Darwin's getifaddrs exposes 32-bit byte counters. IFLIST2 returns the 64-bit values for one interface.
    private static func counters(_ device: String) -> NetworkSample? {
        let index = if_nametoindex(device)
        guard index != 0 else { return nil }
        var mib = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, Int32(index)]
        var size = 0
        guard sysctl(&mib, 6, nil, &size, nil, 0) == 0, size >= MemoryLayout<if_msghdr2>.size else { return nil }
        var buffer = Data(count: size)
        return buffer.withUnsafeMutableBytes { raw -> NetworkSample? in
            guard sysctl(&mib, 6, raw.baseAddress, &size, nil, 0) == 0,
                  size >= MemoryLayout<if_msghdr2>.size else { return nil }
            let header = raw.loadUnaligned(as: if_msghdr2.self)
            guard header.ifm_type == RTM_IFINFO2, header.ifm_index == index, header.ifm_flags & IFF_UP != 0 else { return nil }
            return NetworkSample(source: device, inBytes: header.ifm_data.ifi_ibytes, outBytes: header.ifm_data.ifi_obytes,
                                 time: ProcessInfo.processInfo.systemUptime)
        }
    }
}
