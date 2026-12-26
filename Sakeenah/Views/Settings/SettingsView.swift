import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: DhikrStore
    @StateObject private var notifications = NotificationManager.shared

    @State private var showResetAlert = false
    @State private var reminderStatusMessage: String?

    private var morningTimeBinding: Binding<Date> {
        timeBinding(
            hour: store.reminderSettings.morningHour,
            minute: store.reminderSettings.morningMinute
        ) { h, m in
            store.reminderSettings.morningHour = h
            store.reminderSettings.morningMinute = m
        }
    }

    private var eveningTimeBinding: Binding<Date> {
        timeBinding(
            hour: store.reminderSettings.eveningHour,
            minute: store.reminderSettings.eveningMinute
        ) { h, m in
            store.reminderSettings.eveningHour = h
            store.reminderSettings.eveningMinute = m
        }
    }

    private var sleepTimeBinding: Binding<Date> {
        timeBinding(
            hour: store.reminderSettings.sleepHour,
            minute: store.reminderSettings.sleepMinute
        ) { h, m in
            store.reminderSettings.sleepHour = h
            store.reminderSettings.sleepMinute = m
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("المظهر والقراءة") {
                    Picker("المظهر", selection: $store.appearanceMode) {
                        ForEach(AppAppearanceMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("حجم خط الأذكار")
                            Spacer()
                            Text("\(Int(store.fontSize))")
                                .foregroundStyle(SakeenahTheme.emerald)
                                .monospacedDigit()
                        }
                        Slider(value: $store.fontSize, in: 16...34, step: 1)
                            .tint(SakeenahTheme.emerald)

                        Text(store.formattedText("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"))
                            .font(.system(size: store.fontSize, design: .serif))
                            .foregroundStyle(SakeenahTheme.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 4)
                    }

                    Toggle("إظهار التشكيل", isOn: $store.showTashkeel)
                    Toggle("الاهتزاز اللطيف (Haptics)", isOn: $store.hapticsEnabled)
                    Toggle("صوت نقرة خفيفة للمسبحة", isOn: $store.soundEnabled)
                    Toggle("الانتقال التلقائي بعد إتمام الذكر", isOn: $store.autoAdvance)
                }

                Section {
                    Toggle("أذكار الصباح", isOn: $store.reminderSettings.morningEnabled)
                    if store.reminderSettings.morningEnabled {
                        DatePicker("وقت التنبيه الصباحي", selection: morningTimeBinding, displayedComponents: .hourAndMinute)
                    }

                    Toggle("أذكار المساء", isOn: $store.reminderSettings.eveningEnabled)
                    if store.reminderSettings.eveningEnabled {
                        DatePicker("وقت التنبيه المسائي", selection: eveningTimeBinding, displayedComponents: .hourAndMinute)
                    }

                    Toggle("أذكار النوم", isOn: $store.reminderSettings.sleepEnabled)
                    if store.reminderSettings.sleepEnabled {
                        DatePicker("وقت التنبيه الليلي", selection: sleepTimeBinding, displayedComponents: .hourAndMinute)
                    }

                    Toggle("صلاة الضحى (٩:٣٠ ص)", isOn: $store.reminderSettings.duhaEnabled)
                    Toggle("سنن يوم الجمعة (١٠:٠٠ ص)", isOn: $store.reminderSettings.fridayEnabled)
                    Toggle("تذكير بالذكر كل بضع ساعات", isOn: $store.reminderSettings.periodicEnabled)

                    Button {
                        Task {
                            let granted = await notifications.requestPermission()
                            if granted {
                                await notifications.syncSchedules(with: store.reminderSettings)
                                reminderStatusMessage = "تم تفعيل وجدولة جميع التذكيرات بنجاح."
                            } else {
                                reminderStatusMessage = "يرجى السماح بالإشعارات من إعدادات الآيفون."
                            }
                        }
                    } label: {
                        Label("تطبيق وتفعيل التنبيهات المحلية", systemImage: "bell.badge.fill")
                            .foregroundStyle(SakeenahTheme.emerald)
                    }

                    if let msg = reminderStatusMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(SakeenahTheme.textSecondary)
                    }
                } header: {
                    Text("التنبيهات اليومية")
                } footer: {
                    Text("تعمل جميع الإشعارات محلياً على جهازك دون اتصال بالإنترنت أو أي خادم خارجي.")
                }

                Section("البيانات والنسخ الاحتياطي") {
                    ShareLink(
                        item: store.exportBackupJSON(),
                        preview: SharePreview("نسخة احتياطية — سكينة", icon: Image(systemName: "doc.text.fill"))
                    ) {
                        Label("تصدير بياناتي (JSON)", systemImage: "square.and.arrow.up")
                    }

                    Button(role: .destructive) {
                        showResetAlert = true
                    } label: {
                        Label("مسح سجل التقدم والإحصائيات", systemImage: "trash")
                    }
                }

                Section("حول التطبيق والبناء") {
                    HStack {
                        Text("الإصدار")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                            .foregroundStyle(SakeenahTheme.textSecondary)
                    }
                    HStack {
                        Text("الخصوصية")
                        Spacer()
                        Text("١٠٠٪ على الجهاز • بلا إعلانات")
                            .font(.caption)
                            .foregroundStyle(SakeenahTheme.success)
                    }
                    HStack {
                        Text("بيئة البناء")
                        Spacer()
                        Text("GitHub Actions + XcodeGen")
                            .font(.caption)
                            .foregroundStyle(SakeenahTheme.textSecondary)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(SakeenahTheme.background.ignoresSafeArea())
            .navigationTitle("الإعدادات")
            .onChange(of: store.reminderSettings) { _, newSettings in
                Task { await notifications.syncSchedules(with: newSettings) }
            }
            .alert("مسح جميع إحصائيات التقدم؟", isPresented: $showResetAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("مسح", role: .destructive) {
                    store.resetAllProgress()
                }
            } message: {
                Text("سيتم حذف سلسلة الأيام والتقدم اليومي وسجل التسبيح. ستبقى مفضلاتك وأذكارك الخاصة محفوظة.")
            }
        }
    }

    private func timeBinding(hour: Int, minute: Int, onChange: @escaping (Int, Int) -> Void) -> Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = hour
                comps.minute = minute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                onChange(comps.hour ?? hour, comps.minute ?? minute)
            }
        )
    }
}
