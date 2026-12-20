/// Runs reads one at a time, in the order asked, for the library's reloads (a Show link's, a folder choice's and a pull
/// to refresh). Every read runs and applies what it read; none is skipped or discarded for a newer one. Since each read
/// starts only after the one before it has finished, a later read's results always land after an earlier one's, so
/// nothing needs discarding. And `run` returns only once its own read, which began after the call, has applied: a
/// caller such as a Show link then decides on a listing at least as new as its call (Reality Checker, #207).
@MainActor
public final class SerialReads {
    private var last: Task<Void, Never>?

    public init() {}

    /// Runs `read` after every read asked for before it has finished, and returns once `read` has.
    public func run(_ read: @escaping @MainActor () async -> Void) async {
        let previous = last
        let task = Task { @MainActor in
            await previous?.value
            await read()
        }
        last = task
        await task.value
    }
}
