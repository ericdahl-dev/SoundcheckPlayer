import Testing

import ShowLink

/// What the app does with a link once its library has been read again: one test for each row of the design's outcome
/// table (sp-crosslink design, section 1, with decisions 1 and 7).
@Suite("What a Show link does in the app")
struct ShowLinkOutcomeTests {
    private let show = "2026-12-19 Show"
    private let other = "2026-12-18 Bar"

    /// The usual case: a folder with both ShowRecorder Copies, the link on, nothing playing and no sheet open.
    private func outcome(
        _ request: ShowLinkRequest,
        incomingOn: Bool = true,
        hasFolder: Bool = true,
        listed: [String]? = nil,
        missingCopy: Bool = false,
        otherCopyChosen: Bool = false,
        isBusy: Bool = false
    ) -> ShowLinkOutcome {
        ShowLink.outcome(for: request, incomingOn: incomingOn, hasFolder: hasFolder, listed: listed ?? [other, show],
                         missingCopy: missingCopy, otherCopyChosen: otherCopyChosen, isBusy: isBusy)
    }

    // Availability (decision 7): in the App Store build a link only brings the app to the front.

    @Test("With the link off, a Show link does nothing but bring the app to the front")
    func offShow() {
        #expect(outcome(.show(name: show), incomingOn: false) == .nothing)
    }

    @Test("With the link off, even a malformed link says nothing")
    func offMalformed() {
        #expect(outcome(.malformed, incomingOn: false) == .nothing)
    }

    @Test("With the link off, a Show missing from the folder says nothing")
    func offNotFound() {
        #expect(outcome(.show(name: "Nope"), incomingOn: false) == .nothing)
    }

    // Requests that ask for no Show.

    @Test("A link with no Show only brings the app to the front")
    func foreground() {
        #expect(outcome(.foreground) == .nothing)
    }

    @Test("A malformed link gives the fixed note")
    func malformed() {
        #expect(outcome(.malformed) == .malformedNote)
    }

    @Test("A malformed link while playing still gives the note, which navigates nowhere")
    func malformedBusy() {
        #expect(outcome(.malformed, isBusy: true) == .malformedNote)
    }

    // No folder chosen (Eric, 2026-12-20): the Show is remembered, in memory only, and asked for once a folder is chosen.

    @Test("With no folder chosen, a Show link is remembered and asks for the folder it's in")
    func noFolderShow() {
        #expect(outcome(.show(name: show), hasFolder: false, listed: []) == .waitingForFolder(name: show))
    }

    @Test("With no folder chosen, even while busy, the Show is remembered")
    func noFolderShowBusy() {
        #expect(outcome(.show(name: show), hasFolder: false, listed: [], isBusy: true) == .waitingForFolder(name: show))
    }

    @Test("With no folder chosen, a malformed link leaves the welcome screen as it is")
    func noFolderMalformed() {
        #expect(outcome(.malformed, hasFolder: false, listed: []) == .nothing)
    }

    @Test("With a folder chosen, the same Show request opens if listed, is offered while busy, or is not found")
    func sameRequestWithFolder() {
        // Only the outcome for the request once a folder is chosen. That the app remembers the request and asks again
        // after the folder is read is ContentView's, checked on a device, not here.
        #expect(outcome(.show(name: show)) == .open(show: show))
        #expect(outcome(.show(name: show), isBusy: true) == .offer(show: show))
        #expect(outcome(.show(name: "Nope")) == .notFound(name: "Nope", next: .changeFolder))
    }

    // Found.

    @Test("Found while idle opens that Show's Take list, by its listed name")
    func foundIdle() {
        #expect(outcome(.show(name: show)) == .open(show: show))
    }

    @Test("Found while busy (playing, a start or Restore running, or a sheet open) offers the Show in a banner")
    func foundBusy() {
        #expect(outcome(.show(name: show), isBusy: true) == .offer(show: show))
    }

    @Test("Found in a folder with one Copy opens it: the match is made before the missing Copy is looked at")
    func foundWithMissingCopy() {
        #expect(outcome(.show(name: show), missingCopy: true) == .open(show: show))
    }

    @Test("Found gives the name as listed: an NFD listing is opened by its NFD name")
    func foundGivesListedName() {
        let nfd = "2026-12-19 Cafe\u{301}"
        let request = ShowLink.parse("soundcheckplayer://show?name=2026-12-19%20Caf%C3%A9")
        #expect(outcome(request, listed: [nfd]) == .open(show: nfd))
        if case .open(let name) = outcome(request, listed: [nfd]) {
            #expect(Array(name.utf8) == Array(nfd.utf8))
        }
    }

    @Test("When one Show was picked and the link is for it, it opens when idle and is offered when busy")
    func aloneSameShow() {
        // The app reads the folder again first, so its Takes are fresh either way.
        #expect(outcome(.show(name: show), listed: [show]) == .open(show: show))
        #expect(outcome(.show(name: show), listed: [show], isBusy: true) == .offer(show: show))
    }

    @Test("When one Show was picked and the link is for another, it is the not-found case")
    func aloneOtherShow() {
        #expect(outcome(.show(name: other), listed: [show]) == .notFound(name: other, next: .changeFolder))
        #expect(outcome(.show(name: other), listed: [show], missingCopy: true)
                == .notFound(name: other, next: .chooseOtherCopy))
    }

    // Not found: the note names the Show and offers the next step.

    @Test("Not found in a folder with no ShowRecorder Shows offers ShowRecorder's folder")
    func notFoundNoShows() {
        #expect(outcome(.show(name: show), listed: []) == .notFound(name: show, next: .chooseShowRecorderFolder))
    }

    @Test("Not found in a folder that lacks one ShowRecorder Copy offers the other Copy's folder")
    func notFoundMissingCopy() {
        #expect(outcome(.show(name: "Nope"), missingCopy: true) == .notFound(name: "Nope", next: .chooseOtherCopy))
    }

    @Test("Not found in a folder that lacks one Copy, with that Copy's folder chosen too, offers Change folder")
    func notFoundOtherCopyChosen() {
        // Both Copies are read then, so the Show is in neither: another folder might have it.
        #expect(outcome(.show(name: "Nope"), missingCopy: true, otherCopyChosen: true)
                == .notFound(name: "Nope", next: .changeFolder))
    }

    @Test("Not found in a folder with both Copies offers Change folder")
    func notFoundBothCopies() {
        #expect(outcome(.show(name: "Nope")) == .notFound(name: "Nope", next: .changeFolder))
    }

    @Test("Not found while busy still gives the note, which navigates nowhere")
    func notFoundBusy() {
        #expect(outcome(.show(name: "Nope"), isBusy: true) == .notFound(name: "Nope", next: .changeFolder))
    }

    @Test("No near match: a different case or a prefix is not found")
    func noNearMatch() {
        #expect(outcome(.show(name: "2026-12-19 show")) == .notFound(name: "2026-12-19 show", next: .changeFolder))
        #expect(outcome(.show(name: show), listed: ["2026-12-19 Show 2"]) == .notFound(name: show, next: .changeFolder))
    }

    // Never from a link: the outcome has no case that plays, switches the Mixer or writes, so none can be returned.
}

@Suite("The words a Show link shows")
struct ShowLinkWordingTests {
    @Test("The malformed note is fixed and never carries the link")
    func malformed() {
        #expect(ShowLinkWording.malformed == "That link from ShowRecorder couldn't be read.")
    }

    @Test("A Show remembered with no folder chosen asks for the folder it's in")
    func waitingForFolder() {
        #expect(ShowLinkWording.waitingForFolder(name: "2026-12-19 Show")
                == "To open \"2026-12-19 Show\", choose the folder it's in.")
    }

    @Test("The next step's buttons", arguments: [
        (ShowLinkNextStep.changeFolder, false, "Change folder"),
        (ShowLinkNextStep.chooseShowRecorderFolder, false, "Change folder"),
        (ShowLinkNextStep.chooseOtherCopy, true, "Also use ShowRecorder's Drive folder"),
        (ShowLinkNextStep.chooseOtherCopy, false, "Also use ShowRecorder's Device folder"),
    ])
    func nextStep(step: ShowLinkNextStep, missingDrive: Bool, title: String) {
        #expect(ShowLinkWording.nextStep(step, missingDrive: missingDrive) == title)
    }

    @Test("The next step's short buttons, one line on a landscape iPhone's player column", arguments: [
        (ShowLinkNextStep.changeFolder, false, "Change folder"),
        (ShowLinkNextStep.chooseShowRecorderFolder, false, "Change folder"),
        (ShowLinkNextStep.chooseOtherCopy, true, "Add Drive folder"),
        (ShowLinkNextStep.chooseOtherCopy, false, "Add Device folder"),
    ])
    func nextStepShort(step: ShowLinkNextStep, missingDrive: Bool, title: String) {
        #expect(ShowLinkWording.nextStep(step, missingDrive: missingDrive, short: true) == title)
        // Short enough for one line at Large in the column's action row (about 204 pt wide): at most 18 characters.
        #expect(title.count <= 18)
    }

    @Test("Not found names the Show and the folder")
    func notFound() {
        #expect(ShowLinkWording.notFound(name: "2026-12-19 Show", folder: "Shows")
                == "Couldn't find \"2026-12-19 Show\" in Shows.")
    }

    @Test("Not found with no folder name says this folder")
    func notFoundNoFolder() {
        #expect(ShowLinkWording.notFound(name: "2026-12-19 Show", folder: nil)
                == "Couldn't find \"2026-12-19 Show\" in this folder.")
    }

    @Test("Not found has a shorter line for the player's narrow column that keeps the Show and the folder")
    func notFoundShort() {
        #expect(ShowLinkWording.notFoundShort(name: "Nope", folder: "ShowRecorder Drive")
                == "No \"Nope\" in ShowRecorder Drive.")
        #expect(ShowLinkWording.notFoundShort(name: "2026-12-19 Show", folder: nil) == "No \"2026-12-19 Show\" in this folder.")
        // Shorter than the full line, which stays the VoiceOver label.
        #expect(ShowLinkWording.notFoundShort(name: "Nope", folder: "ShowRecorder Drive").count
                < ShowLinkWording.notFound(name: "Nope", folder: "ShowRecorder Drive").count)
        // The name and folder are cleaned as everywhere else.
        #expect(ShowLinkWording.notFoundShort(name: "a\u{202E}b", folder: "F\u{200B}") == "No \"ab\" in F.")
    }

    @Test("The banner says which Show ShowRecorder sent, with an action to show its Takes")
    func banner() {
        #expect(ShowLinkWording.sent(name: "2026-12-19 Show") == "ShowRecorder sent \"2026-12-19 Show\".")
        #expect(ShowLinkWording.showItsTakes == "Show its Takes")
        #expect(ShowLinkWording.fromShowRecorder == "From ShowRecorder")
    }

    @Test("The banner's text for a Show sent is tried with the source line first, then the name alone, never a cut source")
    func offerCandidates() {
        let candidates = ShowLinkWording.offerCandidates(name: "2026-12-19 Show")
        #expect(candidates == [["2026-12-19 Show", "From ShowRecorder"], ["2026-12-19 Show"]])
        // The name is cleaned as everywhere else.
        #expect(ShowLinkWording.offerCandidates(name: "A\u{202E}B").first?.first == "AB")
    }

    @Test("A link that waits for a folder has an action that chooses one")
    func chooseFolder() {
        #expect(ShowLinkWording.chooseFolder == "Choose folder")
    }

    @Test("A Show opened from a link that has since left the folder says so")
    func gone() {
        #expect(ShowLinkWording.gone == "That Show isn't in this folder now.")
    }

    @Test("The Drive folder hint on a Mac names only the Drive folder")
    func hintMac() {
        #expect(ShowLinkWording.showRecorderHint(onMac: true, onPad: false)
                == "Recording with ShowRecorder? Choose its Drive folder to play its Shows too.")
    }

    @Test("The Drive folder hint on an iPhone or iPad names its place in Files too", arguments: [
        (false, "On My iPhone"), (true, "On My iPad"),
    ])
    func hintIOS(onPad: Bool, place: String) {
        #expect(ShowLinkWording.showRecorderHint(onMac: false, onPad: onPad)
                == "Recording with ShowRecorder? Choose \(place) › ShowRecorder, or its Drive folder, to play its Shows too.")
    }

    @Test("No line has an em dash or a curly quote", arguments: [
        ShowLinkWording.malformed, ShowLinkWording.waitingForFolder(name: "A"),
        ShowLinkWording.nextStep(.chooseOtherCopy, missingDrive: true), ShowLinkWording.nextStep(.chooseOtherCopy, missingDrive: false, short: true), ShowLinkWording.nextStep(.changeFolder, missingDrive: false), ShowLinkWording.notFound(name: "A", folder: "B"),
        ShowLinkWording.notFoundShort(name: "A", folder: "B"), ShowLinkWording.sent(name: "A"),
        ShowLinkWording.showItsTakes, ShowLinkWording.gone, ShowLinkWording.showRecorderHint(onMac: true, onPad: false),
        ShowLinkWording.showRecorderHint(onMac: false, onPad: false),
    ])
    func plainPunctuation(line: String) {
        #expect(!line.contains("\u{2014}"))
        #expect(!line.contains("\u{201C}") && !line.contains("\u{201D}"))
    }
}

/// A Show's name comes from a link or from a folder listing, and either can carry characters that change how text
/// reads. What the note and banner show is cleaned and capped first; matching always uses the name as it is.
@Suite("How a Show's name is shown in a link's note or banner")
struct ShowLinkDisplayNameTests {
    @Test("Format characters are taken out", arguments: [
        ("a\u{202E}b", "ab"), ("a\u{200B}b", "ab"), ("\u{2066}a\u{2069}", "a"), ("a\u{FEFF}b", "ab"), ("a\u{00AD}b", "ab"),
    ])
    func formatCharacters(raw: String, shown: String) {
        #expect(ShowLinkWording.displayName(raw) == shown)
    }

    @Test("Control characters and line or paragraph separators are taken out too")
    func controlsAndSeparators() {
        #expect(ShowLinkWording.displayName("a\nb\u{2028}c\u{2029}d\u{7F}e") == "abcde")
    }

    @Test("A joined emoji loses its joiner and shows as its parts, since U+200D is a format character")
    func joinerSplits() {
        #expect(ShowLinkWording.displayName("\u{1F469}\u{200D}\u{1F467}") == "\u{1F469}\u{1F467}")
    }

    @Test("Accents, emoji and punctuation stay")
    func ordinaryCharactersStay() {
        let name = "2026-12-19 Caf\u{E9} Rock \u{1F3B8} #2?"
        #expect(ShowLinkWording.displayName(name) == name)
    }

    @Test("A name up to the cap is shown whole")
    func atCap() {
        let name = String(repeating: "a", count: ShowLinkWording.maxShownCharacters)
        #expect(ShowLinkWording.displayName(name) == name)
    }

    @Test("A longer name is cut to the cap, ending in an ellipsis")
    func overCap() {
        let shown = ShowLinkWording.displayName(String(repeating: "a", count: 200))
        #expect(shown.count == ShowLinkWording.maxShownCharacters)
        #expect(shown == String(repeating: "a", count: ShowLinkWording.maxShownCharacters - 1) + "\u{2026}")
    }

    @Test("The cap counts characters as seen, so an emoji or an accent is never cut in half")
    func capByCharacter() {
        let shown = ShowLinkWording.displayName(String(repeating: "e\u{301}", count: 100))
        #expect(shown.count == ShowLinkWording.maxShownCharacters)
        #expect(shown.hasPrefix("e\u{301}"))
    }

    @Test("The note, the banner and the waiting line all show the cleaned name")
    func linesUseDisplayName() {
        #expect(ShowLinkWording.notFound(name: "a\u{202E}b", folder: "F\u{200B}") == "Couldn't find \"ab\" in F.")
        #expect(ShowLinkWording.sent(name: "a\u{202E}b") == "ShowRecorder sent \"ab\".")
        #expect(ShowLinkWording.waitingForFolder(name: "a\u{202E}b") == "To open \"ab\", choose the folder it's in.")
    }

    @Test("A name that is only format characters shows as empty quotes, not as nothing")
    func onlyFormat() {
        #expect(ShowLinkWording.sent(name: "\u{200B}") == "ShowRecorder sent \"\".")
    }
}
