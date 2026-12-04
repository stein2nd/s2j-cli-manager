import Foundation

/// Catalog の先頭文字によるページ（CozyBrew `CatalogPageRange` 同型）。
public enum CatalogPageRange: String, CaseIterable, Identifiable, Sendable {
    case aThroughE = "A – E"
    case fThroughJ = "F – J"
    case kThroughO = "K – O"
    case pThroughT = "P – T"
    case uThroughZ = "U – Z"
    case oneThroughFive = "1 – 5"
    case sixThroughZero = "6 – 0"

    public var id: String {
        rawValue
    }

    public func matches(packageName: String) -> Bool {
        guard let character = Self.firstBucketCharacter(in: packageName) else { return false }
        return contains(character)
    }

    private func contains(_ character: Character) -> Bool {
        if let scalar = character.unicodeScalars.first, CharacterSet.decimalDigits.contains(scalar) {
            switch self {
            case .oneThroughFive: return ["1", "2", "3", "4", "5"].contains(String(character))
            case .sixThroughZero: return ["6", "7", "8", "9", "0"].contains(String(character))
            default: return false
            }
        }
        guard let letter = character.unicodeScalars.first, CharacterSet.letters.contains(letter) else {
            return false
        }
        let upper = String(character).uppercased()
        guard let code = upper.unicodeScalars.first?.value, (65 ... 90).contains(code) else { return false }
        switch self {
        case .aThroughE: return (65 ... 69).contains(code)
        case .fThroughJ: return (70 ... 74).contains(code)
        case .kThroughO: return (75 ... 79).contains(code)
        case .pThroughT: return (80 ... 84).contains(code)
        case .uThroughZ: return (85 ... 90).contains(code)
        case .oneThroughFive, .sixThroughZero: return false
        }
    }

    private static func firstBucketCharacter(in text: String) -> Character? {
        for scalar in text.unicodeScalars {
            if CharacterSet.letters.contains(scalar) || CharacterSet.decimalDigits.contains(scalar) {
                return Character(scalar)
            }
        }
        return nil
    }
}
