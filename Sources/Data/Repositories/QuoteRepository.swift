import Foundation

/// Loads curated spiritual quotes from bundled `quotes.json` for Lock Screen widgets and daily reflections.
public actor QuoteRepository {

    private var cachedQuotes: [Quote]?

    public init() {}

    public func getAllQuotes() -> [Quote] {
        if let cachedQuotes {
            return cachedQuotes
        }
        if let decoded = try? BundleAssetLoader.decodeJSON([Quote].self, named: "quotes.json") {
            cachedQuotes = decoded
            return decoded
        }
        return [
            Quote(
                id: 1,
                text: "Perform your prescribed duty, for doing so is better than not working.",
                source: "Bhagavad Gita 3.8"
            )
        ]
    }

    public func getRandomQuote() -> Quote? {
        let all = getAllQuotes()
        return all.randomElement()
    }

    public func getQuoteForToday() -> Quote? {
        let all = getAllQuotes()
        guard !all.isEmpty else { return nil }
        let day = Int(DateTimeUtils.epochDay(for: Date(), in: .current))
        return all[abs(day) % all.count]
    }
}
