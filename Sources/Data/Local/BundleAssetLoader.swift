import Foundation

/// Loads bundled JSON/text resources reliably whether Xcode imports `Resources/Assets/`
/// as a blue folder reference (`Assets/...`) or as a flat yellow resource group.
public enum BundleAssetLoader {

    /// Loads UTF-8 text from the main bundle (or a specified bundle), stripping any leading UTF-8 BOM (`\u{FEFF}`).
    public static func loadString(
        named filename: String,
        subdirectory: String? = nil,
        in bundle: Bundle = .main
    ) throws -> String {
        let data = try loadData(named: filename, subdirectory: subdirectory, in: bundle)
        guard var text = String(data: data, encoding: .utf8) else {
            throw AssetLoadError.invalidUTF8(filename)
        }
        if text.hasPrefix("\u{FEFF}") {
            text.removeFirst()
        }
        return text
    }

    /// Loads raw `Data` from the bundle, trying subdirectory paths (`Assets/...`, `...`, and flat lookup).
    public static func loadData(
        named filename: String,
        subdirectory: String? = nil,
        in bundle: Bundle = .main
    ) throws -> Data {
        guard let url = resolveURL(named: filename, subdirectory: subdirectory, in: bundle) else {
            throw AssetLoadError.resourceNotFound(subdirectory.map { "\($0)/\(filename)" } ?? filename)
        }
        return try Data(contentsOf: url)
    }

    /// Decodes a JSON file from the bundle, automatically stripping any leading UTF-8 BOM.
    public static func decodeJSON<T: Decodable>(
        _ type: T.Type,
        named filename: String,
        subdirectory: String? = nil,
        decoder: JSONDecoder = JSONDecoder(),
        in bundle: Bundle = .main
    ) throws -> T {
        let string = try loadString(named: filename, subdirectory: subdirectory, in: bundle)
        guard let cleanData = string.data(using: .utf8) else {
            throw AssetLoadError.invalidUTF8(filename)
        }
        return try decoder.decode(type, from: cleanData)
    }

    /// Resolves a resource URL across folder-reference and flat-group bundle layouts.
    public static func resolveURL(
        named filename: String,
        subdirectory: String? = nil,
        in bundle: Bundle = .main
    ) -> URL? {
        let nsName = filename as NSString
        let resourceName = nsName.deletingPathExtension
        let ext = nsName.pathExtension.isEmpty ? nil : nsName.pathExtension

        var candidateSubdirs: [String?] = []
        if let subdirectory, !subdirectory.isEmpty {
            let trimmed = subdirectory.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            candidateSubdirs.append("Assets/\(trimmed)")
            candidateSubdirs.append(trimmed)
        }
        candidateSubdirs.append("Assets")
        candidateSubdirs.append(nil)

        for subdir in candidateSubdirs {
            if let url = bundle.url(forResource: resourceName, withExtension: ext, subdirectory: subdir) {
                return url
            }
        }
        return nil
    }

    /// Lists all `.json` filenames available under a logical asset subdirectory (e.g., `"puranas"`).
    public static func listJSONFilenames(subdirectory: String, in bundle: Bundle = .main) -> [String] {
        let trimmed = subdirectory.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        for candidate in ["Assets/\(trimmed)", trimmed] {
            if let urls = bundle.urls(forResourcesWithExtension: "json", subdirectory: candidate), !urls.isEmpty {
                return urls.map(\.lastPathComponent).sorted()
            }
        }
        return []
    }
}

public enum AssetLoadError: Error, LocalizedError, Sendable {
    case resourceNotFound(String)
    case invalidUTF8(String)

    public var errorDescription: String? {
        switch self {
        case .resourceNotFound(let path):
            return "Bundled resource not found: \(path)"
        case .invalidUTF8(let path):
            return "Invalid UTF-8 encoding in resource: \(path)"
        }
    }
}
