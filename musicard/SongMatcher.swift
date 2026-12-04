import Foundation
import MusicKit

/// Kiest uit zoekresultaten de originele studio-opname en mijdt remixen, live-versies e.d.
enum SongMatcher {
    /// Termen die op een andere versie dan het origineel wijzen.
    private static let versionTerms = [
        "remix", "mix", "edit", "live", "karaoke", "instrumental", "acoustic", "akustik",
        "cover", "tribute", "sped up", "slowed", "nightcore", "re-recorded", "rerecorded",
        "version", "demo", "medley", "extended", "club", "dub", "vip",
    ]

    /// Spotify-achtervoegsels als " - 2005 Remaster", " - Original Mix", " - Radio Edit / From ...".
    /// Die verwijzen naar dezelfde opname en verstoren het zoeken.
    private static let noiseSuffix =
        #"(?i)^(\d{4}\s*-?\s*)?(remaster|original|radio|single|from |mono|stereo|\d{4}|edit$)"#

    static func cleanTitle(_ title: String) -> String {
        var result = title
        if let range = result.range(of: " - "),
           result[range.upperBound...].range(of: noiseSuffix, options: .regularExpression) != nil {
            result = String(result[..<range.lowerBound])
        }
        return result.replacingOccurrences(
            of: #"\s*[\(\[][^\)\]]*remaster[^\)\]]*[\)\]]"#, with: "",
            options: [.regularExpression, .caseInsensitive]
        ).trimmingCharacters(in: .whitespaces)
    }

    static func best(in songs: [Song], for entry: SongEntry) -> Song? {
        let wantedTitle = normalize(cleanTitle(entry.title))
        let wantedArtist = normalize(entry.artist)
        // Vraagt de lijst zelf om een remix/live-versie, dan niet afstraffen.
        let wantsVersion = containsVersionTerm(normalize(cleanTitle(entry.title)))

        let scored = songs.map { song -> (Song, Int) in
            let title = normalize(song.title)
            let artist = normalize(song.artistName)
            var score = 0

            if title == wantedTitle { score += 50 }
            else if title.hasPrefix(wantedTitle) || wantedTitle.hasPrefix(title) { score += 25 }
            else if title.contains(wantedTitle) { score += 10 }

            if artist == wantedArtist { score += 40 }
            else if artist.contains(wantedArtist) || wantedArtist.contains(artist) { score += 25 }
            else if sharesWord(artist, wantedArtist) { score += 10 }

            if !wantsVersion {
                let extra = title.replacingOccurrences(of: wantedTitle, with: "")
                if containsVersionTerm(extra) { score -= 60 }
                if let album = song.albumTitle.map(normalize), containsVersionTerm(album) { score -= 15 }
            }
            return (song, score)
        }

        // Bij gelijke score blijft Apple's eigen volgorde (relevantie) leidend.
        let best = scored.enumerated().max { a, b in
            a.element.1 != b.element.1 ? a.element.1 < b.element.1 : a.offset > b.offset
        }
        guard let best, best.element.1 > 0 else { return songs.first }
        return best.element.0
    }

    private static func containsVersionTerm(_ text: String) -> Bool {
        let words = Set(text.split(separator: " ").map(String.init))
        return versionTerms.contains { term in
            term.contains(" ") || term.contains("-") ? text.contains(term) : words.contains(term)
        }
    }

    private static func sharesWord(_ a: String, _ b: String) -> Bool {
        let aw = Set(a.split(separator: " ").filter { $0.count > 2 })
        return b.split(separator: " ").contains { aw.contains($0) }
    }

    private static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacingOccurrences(of: "&", with: " and ")
            .replacingOccurrences(of: "feat.", with: " ")
        let cleaned = folded.unicodeScalars.map {
            CharacterSet.alphanumerics.contains($0) || $0 == "-" ? Character($0) : " "
        }
        return String(cleaned).split(separator: " ").joined(separator: " ")
    }
}
