import Foundation

public struct Purana: Sendable, Identifiable, Equatable, Hashable {
    public static let gunaSattvic = "Sattvic"
    public static let gunaRajasic = "Rajasic"
    public static let gunaTamasic = "Tamasic"

    public let id: String
    public let title: String
    public let titleHi: String
    public let guna: String
    public let principalDeity: String
    public let verseCountTraditional: Int
    public let shortDescription: String
    public let coverColorHex: String
    public let isAvailable: Bool
    public let comingSoonText: String?

    public init(
        id: String,
        title: String,
        titleHi: String,
        guna: String,
        principalDeity: String,
        verseCountTraditional: Int,
        shortDescription: String,
        coverColorHex: String,
        isAvailable: Bool,
        comingSoonText: String? = nil
    ) {
        self.id = id
        self.title = title
        self.titleHi = titleHi
        self.guna = guna
        self.principalDeity = principalDeity
        self.verseCountTraditional = verseCountTraditional
        self.shortDescription = shortDescription
        self.coverColorHex = coverColorHex
        self.isAvailable = isAvailable
        self.comingSoonText = comingSoonText
    }

    public static let all: [Purana] = [
        Purana(id: "bhagavata_purana", title: "Srimad Bhagavatam", titleHi: "श्रीमद् भागवतम्", guna: gunaSattvic, principalDeity: "Krishna", verseCountTraditional: 18_000, shortDescription: "The ripened fruit of the Vedic tree — Krishna's pastimes, the lives of the great devotees, and the science of pure devotion.", coverColorHex: "#1565C0", isAvailable: true),
        Purana(id: "vishnu_purana", title: "Vishnu Purana", titleHi: "विष्णु पुराण", guna: gunaSattvic, principalDeity: "Vishnu", verseCountTraditional: 23_000, shortDescription: "Called the Purana-ratna, the jewel of the Puranas. Dhruva, Prahlada, and the descent of the Ganga.", coverColorHex: "#00838F", isAvailable: true),
        Purana(id: "padma_purana", title: "Padma Purana", titleHi: "पद्म पुराण", guna: gunaSattvic, principalDeity: "Vishnu", verseCountTraditional: 55_000, shortDescription: "The lotus-born creation, the glories of Ekadashi, and the sanctity of Tulasi.", coverColorHex: "#AD1457", isAvailable: true),
        Purana(id: "naradiya_purana", title: "Naradiya Purana", titleHi: "नारदीय पुराण", guna: gunaSattvic, principalDeity: "Vishnu", verseCountTraditional: 25_000, shortDescription: "Narada Muni's instructions on bhakti, vratas, and the holy places of pilgrimage.", coverColorHex: "#4527A0", isAvailable: true),
        Purana(id: "garuda_purana", title: "Garuda Purana", titleHi: "गरुड़ पुराण", guna: gunaSattvic, principalDeity: "Vishnu", verseCountTraditional: 19_000, shortDescription: "Spoken to Garuda — the soul's journey after death and the duties that shape it.", coverColorHex: "#00695C", isAvailable: true),
        Purana(id: "varaha_purana", title: "Varaha Purana", titleHi: "वराह पुराण", guna: gunaSattvic, principalDeity: "Vishnu", verseCountTraditional: 24_000, shortDescription: "The boar incarnation lifting the earth, told to Bhudevi herself.", coverColorHex: "#37474F", isAvailable: true),
        Purana(id: "markandeya_purana", title: "Markandeya Purana", titleHi: "मार्कण्डेय पुराण", guna: gunaRajasic, principalDeity: "Devi", verseCountTraditional: 9_000, shortDescription: "Contains the Devi Mahatmya — the Mother's victory over Mahishasura and the demons of the mind.", coverColorHex: "#B71C1C", isAvailable: true),
        Purana(id: "brahma_purana", title: "Brahma Purana", titleHi: "ब्रह्म पुराण", guna: gunaRajasic, principalDeity: "Brahma", verseCountTraditional: 10_000, shortDescription: "The first of the Puranas by tradition — creation, the sun-god, and the holy Godavari.", coverColorHex: "#E65100", isAvailable: true),
        Purana(id: "brahmanda_purana", title: "Brahmanda Purana", titleHi: "ब्रह्माण्ड पुराण", guna: gunaRajasic, principalDeity: "Brahma", verseCountTraditional: 12_000, shortDescription: "The egg of the cosmos — the vast structure of the universe and the ages within it.", coverColorHex: "#455A64", isAvailable: true),
        Purana(id: "brahma_vaivarta_purana", title: "Brahma Vaivarta Purana", titleHi: "ब्रह्मवैवर्त पुराण", guna: gunaRajasic, principalDeity: "Krishna", verseCountTraditional: 18_000, shortDescription: "Radha and Krishna in Goloka, and the transformations of the creative principle.", coverColorHex: "#6A1B9A", isAvailable: true),
        Purana(id: "bhavishya_purana", title: "Bhavishya Purana", titleHi: "भविष्य पुराण", guna: gunaRajasic, principalDeity: "Surya", verseCountTraditional: 14_500, shortDescription: "The Purana of what is to come — vratas, festivals, and the worship of the sun.", coverColorHex: "#F57F17", isAvailable: true),
        Purana(id: "vamana_purana", title: "Vamana Purana", titleHi: "वामन पुराण", guna: gunaRajasic, principalDeity: "Vishnu", verseCountTraditional: 10_000, shortDescription: "The dwarf brahmana who measured the universe in three steps and humbled a generous king.", coverColorHex: "#2E7D32", isAvailable: true),
        Purana(id: "shiva_purana", title: "Shiva Purana", titleHi: "शिव पुराण", guna: gunaTamasic, principalDeity: "Shiva", verseCountTraditional: 24_000, shortDescription: "Mahadeva's glories — the pillar of light, the poison swallowed for the world, and Sati's devotion.", coverColorHex: "#283593", isAvailable: true),
        Purana(id: "skanda_purana", title: "Skanda Purana", titleHi: "स्कन्द पुराण", guna: gunaTamasic, principalDeity: "Kartikeya", verseCountTraditional: 81_100, shortDescription: "The largest of all Puranas — the birth of Skanda and the mahatmya of countless holy places.", coverColorHex: "#4E342E", isAvailable: true),
        Purana(id: "matsya_purana", title: "Matsya Purana", titleHi: "मत्स्य पुराण", guna: gunaTamasic, principalDeity: "Vishnu", verseCountTraditional: 14_000, shortDescription: "The fish who carried Manu through the deluge and preserved the Vedas.", coverColorHex: "#01579B", isAvailable: true),
        Purana(id: "kurma_purana", title: "Kurma Purana", titleHi: "कूर्म पुराण", guna: gunaTamasic, principalDeity: "Vishnu", verseCountTraditional: 17_000, shortDescription: "The tortoise who bore Mandara mountain while the ocean of milk was churned.", coverColorHex: "#33691E", isAvailable: true),
        Purana(id: "linga_purana", title: "Linga Purana", titleHi: "लिङ्ग पुराण", guna: gunaTamasic, principalDeity: "Shiva", verseCountTraditional: 11_000, shortDescription: "The formless made worshipable — the meaning of the linga and the vows attached to it.", coverColorHex: "#546E7A", isAvailable: true),
        Purana(id: "agni_purana", title: "Agni Purana", titleHi: "अग्नि पुराण", guna: gunaTamasic, principalDeity: "Agni", verseCountTraditional: 15_400, shortDescription: "An encyclopaedia spoken by fire — ritual, medicine, poetics, and statecraft.", coverColorHex: "#BF360C", isAvailable: true)
    ]

    public static func byId(_ id: String) -> Purana? {
        all.first { $0.id == id }
    }
}
