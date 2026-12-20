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
        aloneShow: Bool = false,
        missingCopy: Bool = false,
        isBusy: Bool = false
    ) -> ShowLinkOutcome {
        ShowLink.outcome(for: request, incomingOn: incomingOn, hasFolder: hasFolder, listed: listed ?? [other, show],
                         aloneShow: aloneShow, missingCopy: missingCopy, isBusy: isBusy)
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

    // No folder chosen: the welcome screen already shows the "Choose its Drive folder" hint.

    @Test("With no folder chosen, a Show link leaves the welcome screen as it is")
    func noFolderShow() {
        #expect(outcome(.show(name: show), hasFolder: false, listed: []) == .noFolder)
    }

    @Test("With no folder chosen, a malformed link also leaves the welcome screen as it is")
    func noFolderMalformed() {
        #expect(outcome(.malformed, hasFolder: false, listed: []) == .noFolder)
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

    @Test("When one Show was picked and the link is for it, its Takes are already the first screen")
    func aloneSameShow() {
        #expect(outcome(.show(name: show), listed: [show], aloneShow: true) == .nothing)
        #expect(outcome(.show(name: show), listed: [show], aloneShow: true, isBusy: true) == .nothing)
    }

    @Test("When one Show was picked and the link is for another, it is the not-found case")
    func aloneOtherShow() {
        #expect(outcome(.show(name: other), listed: [show], aloneShow: true) == .notFound(name: other))
        #expect(outcome(.show(name: other), listed: [show], aloneShow: true, missingCopy: true) == .showRecorderHint)
    }

    // Not found.

    @Test("Not found in a folder with no ShowRecorder Shows gives the Drive folder hint")
    func notFoundNoShows() {
        #expect(outcome(.show(name: show), listed: []) == .showRecorderHint)
    }

    @Test("Not found in a folder that lacks one ShowRecorder Copy gives the Drive folder hint")
    func notFoundMissingCopy() {
        #expect(outcome(.show(name: "Nope"), missingCopy: true) == .showRecorderHint)
    }

    @Test("Not found in a folder with both Copies names the Show it looked for")
    func notFoundBothCopies() {
        #expect(outcome(.show(name: "Nope")) == .notFound(name: "Nope"))
    }

    @Test("Not found while busy still gives the note, which navigates nowhere")
    func notFoundBusy() {
        #expect(outcome(.show(name: "Nope"), isBusy: true) == .notFound(name: "Nope"))
    }

    @Test("No near match: a different case or a prefix is not found")
    func noNearMatch() {
        #expect(outcome(.show(name: "2026-12-19 show")) == .notFound(name: "2026-12-19 show"))
        #expect(outcome(.show(name: show), listed: ["2026-12-19 Show 2"]) == .notFound(name: show))
    }

    // Never from a link: the outcome has no case that plays, switches the Mixer or writes, so none can be returned.
}

@Suite("The words a Show link shows")
struct ShowLinkWordingTests {
    @Test("The malformed note is fixed and never carries the link")
    func malformed() {
        #expect(ShowLinkWording.malformed == "That link from ShowRecorder couldn't be read.")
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

    @Test("The banner says which Show ShowRecorder sent, with an action to show its Takes")
    func banner() {
        #expect(ShowLinkWording.sent(name: "2026-12-19 Show") == "ShowRecorder sent \"2026-12-19 Show\".")
        #expect(ShowLinkWording.showItsTakes == "Show its Takes")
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
        ShowLinkWording.malformed, ShowLinkWording.notFound(name: "A", folder: "B"), ShowLinkWording.sent(name: "A"),
        ShowLinkWording.showItsTakes, ShowLinkWording.gone, ShowLinkWording.showRecorderHint(onMac: true, onPad: false),
        ShowLinkWording.showRecorderHint(onMac: false, onPad: false),
    ])
    func plainPunctuation(line: String) {
        #expect(!line.contains("\u{2014}"))
        #expect(!line.contains("\u{201C}") && !line.contains("\u{201D}"))
    }
}
