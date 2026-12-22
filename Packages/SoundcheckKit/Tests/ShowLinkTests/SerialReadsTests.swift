import Testing

import ShowLink

/// The library's reloads (a Show link's, a folder choice's, a pull to refresh): one at a time, in the order asked, and
/// each caller goes on only once its own read has been applied, so a link is never decided on an older listing.
@MainActor
@Suite("Folder reads run one at a time", .timeLimit(.minutes(1)))
struct SerialReadsTests {
    /// Holds a read until the test lets it go.
    @MainActor
    final class Gate {
        private var waiters: [CheckedContinuation<Void, Never>] = []
        private var isOpen = false
        func wait() async {
            guard !isOpen else { return }
            await withCheckedContinuation { waiters.append($0) }
        }
        func open() {
            isOpen = true
            waiters.forEach { $0.resume() }
            waiters = []
        }
    }

    /// Lets other tasks on the main actor run until `done` is true.
    private func settle(until done: () -> Bool) async {
        for _ in 0..<1000 where !done() { await Task.yield() }
    }

    /// Three reloads: the first under way when the other two are asked for. The second must still run, see the
    /// disk as it was when it was asked, and return only after that. (A version that skipped a queued read a newer
    /// one had overtaken returned the second caller early, with the first read's listing.)
    @Test("Reads asked for while another is under way each run after it, and each caller returns after its own read applied")
    func eachCallerSeesItsOwnRead() async {
        let reads = SerialReads()
        let gate = Gate()
        var disk = 1
        var shown = 0
        var log: [String] = []

        let first = Task { @MainActor in
            await reads.run {
                log.append("first starts")
                let seen = disk
                await gate.wait()
                shown = seen
                log.append("first applied")
            }
            log.append("first returns, showing \(shown)")
        }
        await settle { log.contains("first starts") }

        disk = 2  // ShowRecorder recorded the Show after the first read began
        // Each later caller is asked for only once the one before it has called `run` (its "asks" and its call happen
        // in one step on the main actor), so the order asked never depends on how many yields a task needs.
        let second = Task { @MainActor in
            log.append("second asks")
            await reads.run {
                log.append("second starts")
                shown = disk
                log.append("second applied")
            }
            log.append("second returns, showing \(shown)")
        }
        await settle { log.contains("second asks") }
        let third = Task { @MainActor in
            log.append("third asks")
            await reads.run {
                log.append("third starts")
                shown = disk
                log.append("third applied")
            }
            log.append("third returns, showing \(shown)")
        }
        await settle { log.contains("third asks") }
        #expect(reads.pending == 3)
        #expect(!log.contains("second starts"), "the second read waits for the first")

        gate.open()
        await first.value
        await second.value
        await third.value
        // The reads ran one after the other, each applied in full.
        #expect(log.filter { !$0.contains("returns") && !$0.contains("asks") }
                == ["first starts", "first applied", "second starts", "second applied", "third starts", "third applied"])
        // Each caller went on only after its own read applied, so it saw that read or a newer one, never an older one.
        for name in ["first", "second", "third"] {
            let returned = log.firstIndex { $0.hasPrefix("\(name) returns") }
            let applied = log.firstIndex(of: "\(name) applied")
            #expect(returned != nil && applied != nil && returned! > applied!, "\(name) returned before its read applied")
        }
        #expect(log.contains("second returns, showing 2"))
        #expect(log.contains("third returns, showing 2"))
    }

    @Test("Three reads asked at once all run: none is skipped for a newer one")
    func noneSkipped() async {
        let reads = SerialReads()
        var order: [Int] = []
        let tasks = (1...3).map { n in Task { @MainActor in await reads.run { order.append(n) } } }
        for task in tasks { await task.value }
        #expect(order.sorted() == [1, 2, 3])
    }

    /// The library shows it's loading from the first reload asked until the last one queued has applied, with no gap
    /// between two queued reads: `pending` counts the reads asked for and not yet finished, so a caller that returns
    /// while another read waits can leave the loading state on (Reality Checker, #207).
    @Test("Pending counts every read asked for until it has finished, with no gap between queued reads")
    func pendingCoversQueuedReads() async {
        let reads = SerialReads()
        let gate = Gate()
        var started = false
        var pendingWhenFirstReturned: Int?
        #expect(reads.pending == 0)

        let first = Task { @MainActor in
            await reads.run {
                started = true
                await gate.wait()
            }
            pendingWhenFirstReturned = reads.pending
        }
        #expect(reads.pending == 0, "not counted until run is called")
        await settle { started }
        #expect(reads.pending == 1)

        // The second read is held by a gate of its own, so it is still to finish when the first caller returns,
        // however the tasks are scheduled. (Held only by a yield, it could finish first; seen once in CI.)
        let gate2 = Gate()
        let second = Task { @MainActor in await reads.run { await gate2.wait() } }
        await settle { reads.pending == 2 }
        #expect(reads.pending == 2)

        gate.open()
        await first.value
        #expect(pendingWhenFirstReturned == 1, "the second read was still to finish")
        gate2.open()
        await second.value
        #expect(reads.pending == 0)
    }

    /// A Show link remembered before any folder was chosen (case 6). A reload is already under way with no folder (the
    /// launch's, or a pull to refresh). The link arrives and asks for its reload; then the operator chooses the folder,
    /// which stores it at once and asks for its own reload. With `linkFirst` false the folder's reload is asked for
    /// first. Either way the link's reload must return with the chosen folder read, so the Show opens. A version that
    /// skipped a queued read a newer one had overtaken returned the link early with the empty listing, and the link
    /// said "choose the folder" again with the Shows listed (seen on the iPhone and iPad Simulators at a2cfd6a1).
    ///
    /// A link whose own read is already under way when the folder is chosen can't see it from that read; the app asks
    /// such a link again when the folder is chosen (`ContentView.chose`).
    @Test("A remembered link's reload sees the folder just chosen, whichever reload is asked for first",
          arguments: [true, false])
    func rememberedLinkSeesChosenFolder(linkFirst: Bool) async {
        let reads = SerialReads()
        let gate = Gate()
        var stored: String?  // the bookmark
        var listedFolder: String?  // what the library shows
        let show = "2026-12-19 Saturday Show"
        var listed: [String] = []
        var log: [String] = []
        func read(_ name: String) async {
            log.append("\(name) reads")
            let folder = stored
            if name == "earlier" { await gate.wait() }  // still reading when the link comes
            await Task.yield()  // the read happens off the main actor
            listedFolder = folder
            listed = folder == nil ? [] : [show]
        }

        let earlier = Task { @MainActor in await reads.run { await read("earlier") } }
        await settle { log.contains("earlier reads") }

        func askLink() -> Task<ShowLinkOutcome, Never> {
            Task { @MainActor in
                log.append("link asks")
                await reads.run { await read("link") }
                return ShowLink.outcome(for: .show(name: show), incomingOn: true, hasFolder: listedFolder != nil,
                                        listed: listed, missingCopy: false, otherCopyChosen: false, isBusy: false)
            }
        }
        func chooseFolder() -> Task<Void, Never> {
            stored = "Shows"  // `choose` stores the folder before its reload is asked for
            return Task { @MainActor in
                log.append("folder asks")
                await reads.run { await read("folder") }
            }
        }
        let link: Task<ShowLinkOutcome, Never>
        let folder: Task<Void, Never>
        if linkFirst {
            link = askLink()
            await settle { log.contains("link asks") }
            folder = chooseFolder()
            await settle { log.contains("folder asks") }
        } else {
            folder = chooseFolder()
            await settle { log.contains("folder asks") }
            link = askLink()
            await settle { log.contains("link asks") }
        }
        // The order asked is the order given, and both wait behind the earlier read.
        #expect(log == ["earlier reads"] + (linkFirst ? ["link asks", "folder asks"] : ["folder asks", "link asks"]))

        gate.open()
        let outcome = await link.value
        #expect(outcome == .open(show: show))
        await folder.value
        await earlier.value
    }
}
