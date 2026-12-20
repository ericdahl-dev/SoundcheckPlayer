/// Runs reads one at a time, in the order asked, for the library's reloads (a Show link's, a folder choice's and a pull
/// to refresh). Every read runs and applies what it read; none is skipped or discarded for a newer one. Since each read
/// starts only after the one before it has finished, a later read's results always land after an earlier one's, so
/// nothing needs discarding. And `run` returns only once its own read, which began after the call, has applied: a
/// caller such as a Show link then decides on a listing at least as new as its call (Reality Checker, #207).
@MainActor
public final class SerialReads {
    private var last: Task<Void, Never>?

    /// The reads asked for that haven't finished, the one under way included. It goes up the moment `run` is called
    /// and down only when that read is done, so between two queued reads it never drops to 0: a loading state kept
    /// while it is above 0 doesn't flicker off and on (Reality Checker, #207).
    public private(set) var pending = 0

    public init() {}

    /// Runs `read` after every read asked for before it has finished, and returns once `read` has.
    ///
    /// `read` must never call `run` on this same `SerialReads`, directly or through something it awaits: that inner
    /// read would wait for `read` to finish, and `read` for it, so both would wait forever.
    public func run(_ read: @escaping @MainActor () async -> Void) async {
        pending += 1
        let previous = last
        let task = Task { @MainActor in
            await previous?.value
            await read()
            pending -= 1
        }
        last = task
        await task.value
    }
}
