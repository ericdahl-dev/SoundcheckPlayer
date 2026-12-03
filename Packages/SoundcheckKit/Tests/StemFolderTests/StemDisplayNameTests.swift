import Testing

@testable import StemFolder

@Suite("A Folder of Stems' names on the meters, cleaned up (#67)")
struct StemDisplayNameTests {
    @Test("The number prefix goes and the words split", arguments: [
        ("02_Percussion1", "Percussion 1"),
        ("11_ElecPianoPad", "Elec Piano Pad"),
        ("01_Drums", "Drums"),
        ("07 Bass-DI", "Bass DI"),
        ("3. Lead_Vox", "Lead Vox"),
        ("BV2", "BV 2"),
        ("OH L", "OH L"),
        ("Kick In", "Kick In"),
        ("12_Synth.wav", "Synth"),
    ])
    func cleaned(file: String, shown: String) {
        #expect(StemDisplayName.name(file) == shown)
    }

    @Test("A name that is only a number keeps it, rather than going blank")
    func onlyNumber() {
        #expect(StemDisplayName.name("03") == "03")
    }
}
