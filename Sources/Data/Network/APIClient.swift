import Foundation

public enum APIError: Error, LocalizedError, Sendable {
    case invalidURL
    case httpStatus(Int)
    case emptyBody
    case decodingFailed(String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid API URL."
        case .httpStatus(let code): return "Request failed with HTTP \(code)."
        case .emptyBody: return "Server returned an empty response."
        case .decodingFailed(let detail): return "Failed to parse response: \(detail)"
        }
    }
}

public actor APIClient {
    private let session: URLSession
    private let decoder: JSONDecoder

    public init(timeoutSeconds: TimeInterval = 30) {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeoutSeconds
        config.timeoutIntervalForResource = timeoutSeconds * 2
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.7.3"
        config.httpAdditionalHeaders = [
            "User-Agent": "BhagwanBharose/\(version) iOS"
        ]
        self.session = URLSession(configuration: config)
        self.decoder = JSONDecoder()
    }

    public func getData(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.emptyBody
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw APIError.httpStatus(httpResponse.statusCode)
        }
        return data
    }

    public func getJSON<T: Decodable & Sendable>(url: URL, as type: T.Type) async throws -> T {
        let data = try await getData(url: url)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingFailed(error.localizedDescription)
        }
    }
}
