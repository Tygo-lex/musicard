import Foundation

/// Een Hitster-editie. Nieuwe editie toevoegen: zet `<bestand>.txt` in Resources
/// (één regel per kaart, "Artiest - Titel", regel N = kaart N) en voeg hier een case toe.
enum SongListType: String, CaseIterable {
    case standard
    case xmas
    case movies
    case schlager
    case guiltyPleasure

    /// Bestandsnaam (zonder .txt) in de app-bundle.
    var filename: String {
        switch self {
        case .standard: return "list"
        case .xmas: return "xmas"
        case .movies: return "movi"
        case .schlager: return "schl"
        case .guiltyPleasure: return "gupl"
        }
    }

    /// Editiecode zoals die in de QR-URL staat. `nil` voor de originele editie.
    var editionCode: String? {
        switch self {
        case .standard: return nil
        case .xmas: return "aaaa0037"
        case .movies: return "aaaa0027"
        case .schlager: return "aaaa0007"
        case .guiltyPleasure: return "aaaa0006"
        }
    }

    static func from(editionCode code: String) -> SongListType? {
        allCases.first { $0.editionCode == code.lowercased() }
    }
}

struct SongEntry: Identifiable, Hashable {
    let id: Int
    let listType: SongListType
    let artist: String
    let title: String
    /// Optionele ISRC (exacte opname). Formaat in de lijst: "Artiest - Titel | ISRC".
    let isrc: String?

    init(id: Int, listType: SongListType = .standard, rawLine: String) {
        self.id = id
        self.listType = listType

        // Splits op " - " zodat artiesten als "Run-D.M.C." heel blijven.
        var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines.union(["\u{FEFF}"]))
        if let range = line.range(of: #"\|\s*[A-Za-z]{2}[A-Za-z0-9]{3}[0-9]{7}$"#, options: .regularExpression) {
            isrc = line[range].dropFirst().trimmingCharacters(in: .whitespaces).uppercased()
            line = line[..<range.lowerBound].trimmingCharacters(in: .whitespaces)
        } else {
            isrc = nil
        }
        if let range = line.range(of: " - ") {
            artist = line[..<range.lowerBound].trimmingCharacters(in: .whitespaces)
            title = line[range.upperBound...].trimmingCharacters(in: .whitespaces)
        } else {
            artist = line
            title = line
        }
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(listType)
    }

    static func == (lhs: SongEntry, rhs: SongEntry) -> Bool {
        lhs.id == rhs.id && lhs.listType == rhs.listType
    }
}
