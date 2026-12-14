import Foundation

enum UpdateStatus {
    case idle, checking, available, current, failed

    static func result(data: Data, response: URLResponse, version: String) -> UpdateStatus {
        struct Release: Decodable {
            let tagName: String
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              let release = try? decoder.decode(Release.self, from: data),
              release.tagName.range(of: #"^v?[0-9]+(\.[0-9]+)+$"#, options: .regularExpression) != nil
        else { return .failed }
        let latest = release.tagName.drop(while: { $0 == "v" })
        return version.compare(String(latest), options: .numeric) == .orderedAscending ? .available : .current
    }
}
