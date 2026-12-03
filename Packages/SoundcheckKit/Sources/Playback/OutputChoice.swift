/// Which output a Mac plays to (#10). An iPhone or iPad plays to its current route; a Mac has a list of output devices,
/// and the operator picks the interface, which is remembered by its Core Audio UID (stable across replugging, unlike
/// its device ID). Pure, so it's tested anywhere; the app lists the devices.
public enum OutputChoice {
    /// One output device as Core Audio lists it.
    public struct Output: Equatable, Sendable {
        public var uid: String
        public var name: String
        public var outputs: Int

        public init(uid: String, name: String, outputs: Int) {
            self.uid = uid
            self.name = name
            self.outputs = outputs
        }
    }

    /// The remembered output if it's connected; else the one with the most outputs (the mixer, not the Mac's own
    /// speakers), the first listed on a tie. The remembered UID is kept, so replugging the interface picks it again.
    public static func pick(remembered: String?, from connected: [Output]) -> Output? {
        if let match = connected.first(where: { $0.uid == remembered }) { return match }
        return connected.reduce(nil) { best, output in output.outputs > (best?.outputs ?? 0) ? output : best }
    }
}
