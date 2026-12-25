import SwiftUI

struct PrivacyDashboardView: View {
    @EnvironmentObject private var store: DocumentStore
    @State private var records: [AIProvenance] = []
    @State private var showClearConfirm = false

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(Color.crispSuccess.opacity(0.14)).frame(width: 46, height: 46)
                        Image(systemName: "hand.raised.fill")
                            .foregroundStyle(Color.crispSuccess)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(format: String(localized: "%lld cloud requests in the last 30 days"), store.cloudUploadCount()))
                            .font(.headline)
                            .foregroundStyle(Color.crispInk)
                        Text("On-device scanning, OCR, and local answers are never uploaded and do not appear here.")
                            .font(.caption)
                            .foregroundStyle(Color.crispInkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 4)
            }
            Section {
                if records.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "lock.shield.fill")
                            .font(.largeTitle)
                            .foregroundStyle(Color.crispSuccess)
                        Text("No cloud requests yet")
                            .font(.headline)
                            .foregroundStyle(Color.crispInk)
                        Text("Only requests you explicitly send to Cloud AI or your own API key are listed here.")
                            .font(.subheadline)
                            .foregroundStyle(Color.crispInkSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                } else {
                    ForEach(records, id: \.id) { record in
                        recordRow(record)
                    }
                }
            } header: {
                Text("Outbound AI log")
            } footer: {
                Text("Each entry shows the task, engine, model, token counts, credits, and result. Document images and prompts are never logged here.")
            }
            if !records.isEmpty {
                Section {
                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        HStack {
                            Spacer()
                            Text("Clear log")
                            Spacer()
                        }
                    }
                    .accessibilityLabel(Text("Clear log"))
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.pageBackground.ignoresSafeArea())
        .navigationTitle(Text("Privacy Dashboard"))
        .navigationBarTitleDisplayMode(.inline)
        .task { load() }
        .onChange(of: store.revision) { _, _ in load() }
        .confirmationDialog(Text("Clear the outbound AI log?"), isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("Clear log", role: .destructive) {
                store.clearProvenance()
                load()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func load() {
        records = store.provenanceLog(limit: 100)
    }

    private func recordRow(_ record: AIProvenance) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: record.engine == .byo ? "key.fill" : "cloud.fill")
                    .font(.caption)
                    .foregroundStyle(Color.crispCobalt)
                    .frame(width: 26, height: 26)
                    .background(Color.crispCobalt.opacity(0.1), in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(taskTitle(record.task))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.crispInk)
                    Text(record.engine == .byo ? String(localized: "Your API key") : "GLM-5.3-Flash")
                        .font(.caption2)
                        .foregroundStyle(Color.crispInkSecondary)
                }
                Spacer()
                Text(record.status == "ok" ? String(localized: "OK") : String(localized: "Refunded"))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(record.status == "ok" ? Color.crispSuccess : Color.crispSignal)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background((record.status == "ok" ? Color.crispSuccess : Color.crispSignal).opacity(0.12), in: Capsule())
            }
            Text(record.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(Color.crispInkSecondary)
            HStack(spacing: 10) {
                if !record.model.isEmpty {
                    Text(record.model)
                }
                if record.tokensIn > 0 || record.tokensOut > 0 {
                    Text(String(format: String(localized: "Tokens: %lld in / %lld out"), record.tokensIn, record.tokensOut))
                }
                if record.creditCost > 0 {
                    Text(String(format: String(localized: "Credits: %lld"), record.creditCost))
                }
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(Color.crispInkSecondary)
            if !record.note.isEmpty && record.status != "ok" {
                Text(record.note)
                    .font(.caption2)
                    .foregroundStyle(Color.crispInkSecondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private func taskTitle(_ task: String) -> String {
        switch task {
        case "ask": return String(localized: "Ask")
        case "contract": return String(localized: "Contract check")
        case "translate": return String(localized: "Translate")
        case "receipt": return String(localized: "Receipt AI check")
        case "transcribe": return String(localized: "Handwriting transcription")
        case "verifyErase": return String(localized: "Erase check")
        default: return task.capitalized
        }
    }
}
