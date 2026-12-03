import Foundation

/// How a Folder of Stems' file is named on the meters (#67): "02_Percussion1" as "Percussion 1". The channel number
/// is already on the lane, so the prefix goes; underscores, dashes and run-together words become spaces.
public enum StemDisplayName {
    public static func name(_ file: String) -> String {
        var base = file
        if StemFolderScan.audioExtensions.contains((file as NSString).pathExtension.lowercased()) {
            base = (file as NSString).deletingPathExtension
        }
        // The number prefix and what separates it: "02_", "07 ", "3. ".
        let unprefixed = base.replacing(/^\d+[\s_.\-]*/, with: "")
        guard unprefixed.contains(where: \.isLetter) else { return base }
        var words = ""
        var previous: Character?
        for character in unprefixed {
            if character == "_" || character == "-" || character == " " {
                if !words.hasSuffix(" ") { words.append(" ") }
                previous = " "
                continue
            }
            if let previous, previous != " " {
                // "ElecPiano": lower then upper. "Percussion1": a letter then a digit.
                let split = (previous.isLowercase && character.isUppercase) || (previous.isLetter && character.isNumber)
                if split { words.append(" ") }
            }
            words.append(character)
            previous = character
        }
        return words.trimmingCharacters(in: .whitespaces)
    }
}
