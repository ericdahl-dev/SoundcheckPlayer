import Testing

import ShowLink

/// The library's reloads (a Show link's, a folder choice's, a pull to refresh): one at a time, in the order asked, and
/// each caller goes on only once its own read has been applied, so a link is never decided on an older listing.
@MainActor
@Suite("Folder reads run one at a time")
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

    @Test("A read asked for while another is under way starts only after it, and each caller returns after its own read applied")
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
        let second = Task { @MainActor in
            await reads.run {
                log.append("second starts")
                shown = disk
                log.append("second applied")
            }
            log.append("second returns, showing \(shown)")
        }
        await settle { false }
        #expect(!log.contains("second starts"), "the second read waits for the first")

        gate.open()
        await first.value
        await second.value
        // The reads ran one after the other, each applied in full.
        #expect(log.filter { !$0.contains("returns") }
                == ["first starts", "first applied", "second starts", "second applied"])
        // Each caller went on only after its own read applied, so it saw that read or a newer one, never an older one.
        let firstReturn = log.firstIndex { $0.hasPrefix("first returns") }
        let secondReturn = log.firstIndex { $0.hasPrefix("second returns") }
        #expect(firstReturn.map { $0 > log.firstIndex(of: "first applied")! } == true)
        #expect(secondReturn.map { $0 > log.firstIndex(of: "second applied")! } == true)
        #expect(log.contains("second returns, showing 2"))
    }

    @Test("Three reads asked at once all run: none is skipped for a newer one")
    func noneSkipped() async {
        let reads = SerialReads()
        var order: [Int] = []
        let tasks = (1...3).map { n in Task { @MainActor in await reads.run { order.append(n) } } }
        for task in tasks { await task.value }
        #expect(order.sorted() == [1, 2, 3])
    }
}
