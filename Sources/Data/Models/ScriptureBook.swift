import Foundation

public struct ScriptureBook: Sendable, Identifiable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let totalChapters: Int
    public let canonicalVerses: Int
    public let language: String
    public let primaryTranslation: String
    public let licenseNote: String
    public let coverColorHex: String
    public let category: String
    public let shortDescription: String
    public let isAvailable: Bool
    public let comingSoonText: String?
    public let useSwipeNavigation: Bool
    public let hasCantoDivision: Bool

    public init(
        id: String,
        title: String,
        subtitle: String,
        totalChapters: Int,
        canonicalVerses: Int,
        language: String = "Sanskrit",
        primaryTranslation: String,
        licenseNote: String,
        coverColorHex: String,
        category: String,
        shortDescription: String,
        isAvailable: Bool,
        comingSoonText: String? = nil,
        useSwipeNavigation: Bool = false,
        hasCantoDivision: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.totalChapters = totalChapters
        self.canonicalVerses = canonicalVerses
        self.language = language
        self.primaryTranslation = primaryTranslation
        self.licenseNote = licenseNote
        self.coverColorHex = coverColorHex
        self.category = category
        self.shortDescription = shortDescription
        self.isAvailable = isAvailable
        self.comingSoonText = comingSoonText
        self.useSwipeNavigation = useSwipeNavigation
        self.hasCantoDivision = hasCantoDivision
    }

    public static let allBooks: [ScriptureBook] = [
        ScriptureBook(
            id: "bhagavad_gita",
            title: "Bhagavad Gita",
            subtitle: "The Song of God",
            totalChapters: 18,
            canonicalVerses: 700,
            primaryTranslation: "Public Domain",
            licenseNote: "Sanskrit text and translation are in the public domain.",
            coverColorHex: "#FF9500",
            category: "Yoga Shastra",
            shortDescription: "The eternal dialogue between Krishna and Arjuna on the battlefield of Kurukshetra — covering dharma, devotion, knowledge, and the nature of the self.",
            isAvailable: true,
            useSwipeNavigation: true
        ),
        ScriptureBook(
            id: "srimad_bhagavatam",
            title: "Srimad Bhagavatam",
            subtitle: "The Story of the Fortunate One",
            totalChapters: 335,
            canonicalVerses: 18000,
            primaryTranslation: "Public Domain",
            licenseNote: "Ancient text. Public domain.",
            coverColorHex: "#1565C0",
            category: "Purana",
            shortDescription: "The Mahapurana on the glory of Bhagavan Vishnu — spanning 12 cantos, the creation of the universe, the lives of devotees, and the story of Krishna.",
            isAvailable: true,
            useSwipeNavigation: true,
            hasCantoDivision: true
        ),
        ScriptureBook(
            id: "isha_upanishad",
            title: "Isha Upanishad",
            subtitle: "The Lord of All",
            totalChapters: 1,
            canonicalVerses: 18,
            primaryTranslation: "Max Müller, 1879 (Public Domain)",
            licenseNote: "Public domain translation.",
            coverColorHex: "#26A69A",
            category: "Upanishad",
            shortDescription: "18 verses on the nature of the Self and the universe.",
            isAvailable: true
        ),
        ScriptureBook(
            id: "vishnu_sahasranama",
            title: "Vishnu Sahasranama",
            subtitle: "A Thousand Names of Vishnu",
            totalChapters: 1,
            canonicalVerses: 107,
            primaryTranslation: "Public Domain translation",
            licenseNote: "Ancient text. Public domain.",
            coverColorHex: "#FFBD7F",
            category: "Stotra",
            shortDescription: "The thousand names of Lord Vishnu, from the Anushasana Parva of the Mahabharata.",
            isAvailable: true
        ),
        ScriptureBook(
            id: "katha_upanishad",
            title: "Katha Upanishad",
            subtitle: "The Secret of Death",
            totalChapters: 2,
            canonicalVerses: 119,
            primaryTranslation: "Max Müller, 1884 (Public Domain)",
            licenseNote: "Public domain translation.",
            coverColorHex: "#8B5E3C",
            category: "Upanishad",
            shortDescription: "Nachiketa's dialogue with Yama about the soul and immortality.",
            isAvailable: true
        ),
        ScriptureBook(
            id: "kena_upanishad",
            title: "Kena Upanishad",
            subtitle: "By Whom?",
            totalChapters: 1,
            canonicalVerses: 35,
            primaryTranslation: "Max Müller, 1879 (Public Domain)",
            licenseNote: "Public domain translation.",
            coverColorHex: "#7E57C2",
            category: "Upanishad",
            shortDescription: "An inquiry into the power behind all powers — the supreme Brahman.",
            isAvailable: false,
            comingSoonText: "Coming in next update"
        ),
        ScriptureBook(
            id: "mundaka_upanishad",
            title: "Mundaka Upanishad",
            subtitle: "The Shaven Head",
            totalChapters: 3,
            canonicalVerses: 64,
            primaryTranslation: "Max Müller, 1884 (Public Domain)",
            licenseNote: "Public domain translation.",
            coverColorHex: "#5C6BC0",
            category: "Upanishad",
            shortDescription: "Two kinds of knowledge — the higher and the lower — and the path to Brahman.",
            isAvailable: false,
            comingSoonText: "Coming in next update"
        ),
        ScriptureBook(
            id: "mandukya_upanishad",
            title: "Mandukya Upanishad",
            subtitle: "The Frog",
            totalChapters: 1,
            canonicalVerses: 12,
            primaryTranslation: "Max Müller, 1879 (Public Domain)",
            licenseNote: "Public domain translation.",
            coverColorHex: "#00897B",
            category: "Upanishad",
            shortDescription: "The shortest Upanishad — 12 verses on the syllable Om and the four states of consciousness.",
            isAvailable: false,
            comingSoonText: "Coming in next update"
        )
    ]

    public static func byId(_ id: String) -> ScriptureBook? {
        allBooks.first { $0.id == id }
    }
}
