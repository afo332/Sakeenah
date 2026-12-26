import SwiftUI

struct AddCustomDhikrView: View {
    @EnvironmentObject private var store: DhikrStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var text = ""
    @State private var count = 1
    @State private var note = ""

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("عنوان الذكر أو الدعاء") {
                    TextField("مثال: دعاء للوالدين", text: $title)
                }

                Section("النص") {
                    TextEditor(text: $text)
                        .frame(minHeight: 110)
                }

                Section("التكرار اليومي") {
                    Stepper(value: $count, in: 1...1000) {
                        HStack {
                            Text("عدد المرات")
                            Spacer()
                            Text("\(count)")
                                .font(.headline)
                                .foregroundStyle(SakeenahTheme.emerald)
                                .monospacedDigit()
                        }
                    }
                }

                Section("ملاحظة أو فضل (اختياري)") {
                    TextField("تذكير أو نية...", text: $note)
                }
            }
            .scrollContentBackground(.hidden)
            .background(SakeenahTheme.background.ignoresSafeArea())
            .navigationTitle("إضافة ذكر خاص")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("حفظ") {
                        store.addCustomDhikr(title: title, text: text, count: count, note: note)
                        HapticsManager.success(enabled: store.hapticsEnabled)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
