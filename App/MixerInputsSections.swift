import SwiftUI

/// The Mixer sheet's inputs (#76): each input on its preamp (AD) or USB, its USB trim and its AD gain (read only), with
/// all to USB, all to AD and every USB trim to 0 dB. Each change is saved first, so Restore puts it back.
struct MixerInputsSections: View {
    let routing: MixerRouting

    var body: some View {
        if routing.address.isEmpty {
            Section("Inputs") {
                // The line above the address says what setting it does; this only says where the inputs will be (UX-20).
                Text("The mixer's inputs show here once its IP address is filled in below.").font(.footnote)
            }
        } else if routing.switchesInBlocks {
            // An X32 or M32 (#104): no switch per input and no USB trims, so only the reason is shown.
            Section("Inputs") {
                Text(routing.inputsNote ?? "").font(.footnote)
            }
            .task(id: routing.address) { await routing.refreshInputs() }
        } else {
            let disabled = routing.inputs.isEmpty || routing.isBusyWithInputs
            Section {
                ForEach(routing.inputs) { input in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(input.label).font(.callout.weight(.bold)).monospacedDigit()
                                if let name = input.name { Text(name).font(.callout).lineLimit(1) }
                            }
                            Text("USB trim \(Self.db(input.trimDb)) · AD gain \(Self.db(input.adGainDb))")
                                .font(.footnote).monospacedDigit().secondaryText()
                        }
                        Spacer()
                        Picker(input.label, selection: Binding(
                            get: { input.onUSB ?? false },
                            set: { onUSB in Task { await routing.setSource(of: input.id, toUSB: onUSB) } })) {
                            Text("AD").tag(false)
                            Text("USB").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                        .disabled(input.onUSB == nil)
                    }
                    .accessibilityElement(children: .contain)
                }
                HStack {
                    Button("All to USB") { Task { await routing.setAllSources(toUSB: true) } }
                    Spacer()
                    Button("All to AD") { Task { await routing.setAllSources(toUSB: false) } }
                }
                .buttonStyle(.borderless)
                Button("Set all USB trims to 0 dB") { Task { await routing.setAllUSBTrimsToZero() } }
            } header: {
                HStack {
                    Text("Inputs")
                    if routing.isBusyWithInputs { ProgressView().controlSize(.small) }
                }
            } footer: {
                // Says what AD and USB are (UX-19).
                Text(routing.inputsNote ?? "AD is the channel's own input on the mixer; USB plays from SoundcheckPlayer. "
                     + "AD gain is shown only, never changed. Restore puts back the inputs and trims.")
            }
            .disabled(disabled)
            .task(id: routing.address) { await routing.refreshInputs() }
        }
    }

    /// "+4.5 dB", "0 dB"; "-" when not read.
    static func db(_ value: Double?) -> String {
        guard let value else { return "-" }
        return value == 0 ? "0 dB" : value.formatted(.number.precision(.fractionLength(0...2)).sign(strategy: .always())) + " dB"
    }
}
