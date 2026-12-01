import Foundation

public actor IpAPIService {
    public static let endpointURL = URL(string: "https://ipapi.co/json/")!
    private let client: APIClient

    public init(client: APIClient) {
        self.client = client
    }

    public func getIpLocation() async throws -> IpApiResponse {
        try await client.getJSON(url: Self.endpointURL, as: IpApiResponse.self)
    }
}
