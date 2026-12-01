import SwiftUI
import UIKit

/// 「设置 → 通用 → 关于本机」：点任意一行进入修改页，直接改里面的内容
struct AboutView: View {
    @State private var counts = MediaCounts()
    @State private var overrides: [String: String] = AboutOverrides.load()
    @State private var warrantyActive: Bool = UserDefaults.standard.object(forKey: "about.warrantyActive") as? Bool ?? false
    @State private var editTarget: EditTarget?
    @State private var showAnnouncement = false
    @AppStorage("announcement.shown") private var announcementShown = false
    /// 型号行显示方式：有的机器是「型号号码」，有的是「型号」
    @AppStorage("about.modelStyle") private var modelStyleRaw: String = ModelStyle.number.rawValue

    private var carriers: [String] { AboutInfo.carriers }
    private var modelStyle: ModelStyle { ModelStyle(rawValue: modelStyleRaw) ?? .number }
    private let warrantyDateKey = "到期日期"

    var body: some View {
        List {
            Section {
                editRow("名称", AboutInfo.deviceName, chevron: true)
                editRow("iOS 版本", AboutInfo.systemVersion, chevron: true)
                editRow("型号名称", AboutInfo.marketingName)
                editRow(modelStyle.title, modelStyle == .number ? AboutInfo.modelNumber : AboutInfo.regulatoryModel)
                editRow("序列号", AboutInfo.serialNumber)
            }

            Section {
                NavigationLink {
                    WarrantyView(
                        active: Binding(
                            get: { warrantyActive },
                            set: { setWarrantyActive($0) }
                        ),
                        dateText: Binding(
                            get: { warrantyDateText },
                            set: { setWarrantyDate($0) }
                        )
                    )
                } label: {
                    HStack(spacing: 8) {
                        Text(warrantyActive ? "有限保修" : "保障已过期")
                            .font(.system(size: 17))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 8)
                        if warrantyActive {
                            Text("到期日期 \(warrantyDateText)")
                                .font(.system(size: 17))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(minHeight: RowMetrics.height)
                }
                .settingRowLayout(separatorLeading: 0)
            }

            Section {
                editRow("歌曲", counts.songs)
                editRow("视频", counts.videos)
                editRow("照片", counts.photos)
                editRow("应用程序", AboutInfo.applicationsCount)
                editRow("容量", AboutInfo.capacity)
                editRow("可用容量", AboutInfo.availableCapacity)
            }

            Section {
                editRow("无线局域网地址", AboutInfo.wifiAddress)
                editRow("蓝牙", AboutInfo.bluetoothAddress)
                editRow("调制解调器固件", AboutInfo.modemFirmware)
                editRow("SEID", AboutInfo.seid)
                editRow("运营商锁", AboutInfo.carrierLock)
            }

            simSections

            Section {
                NavigationLink {
                    ModelStyleView(styleRaw: $modelStyleRaw)
                } label: {
                    HStack(spacing: 8) {
                        Text("型号显示")
                            .font(.system(size: 17))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 8)
                        Text(modelStyle.title)
                            .font(.system(size: 17))
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .frame(minHeight: RowMetrics.height)
                }
                .settingRowLayout(separatorLeading: 0)

                NavigationLink {
                    LiveActivityView()
                } label: {
                    Text("实时活动")
                        .font(.system(size: 17))
                        .frame(minHeight: RowMetrics.height)
                }
                .settingRowLayout(separatorLeading: 0)

                NavigationLink {
                    CertificateTrustView()
                } label: {
                    Text("证书信任设置")
                        .font(.system(size: 17))
                        .frame(minHeight: RowMetrics.height)
                }
                .settingRowLayout(separatorLeading: 0)
            }
        }
        .navigationTitle("关于本机")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                } label: {
                    Image(systemName: "chevron.left")
                }
            }
        }
        .task {
            counts = await MediaCounts.load()
            ensureWarrantyDate()
            if !announcementShown {
                announcementShown = true
                showAnnouncement = true
            }
        }
        .sheet(isPresented: $showAnnouncement) {
            AnnouncementView()
        }
        .navigationDestination(item: $editTarget) { target in
            EditValueView(title: target.title, text: editBinding(target))
        }
    }

    // MARK: - SIM 卡

    @ViewBuilder
    private var simSections: some View {
        if carriers.count >= 2 {
            Section("主卡") {
                editRow("网络", carriers[0], key: "主号网络")
                editRow("运营商", carrierLabel(0), key: "主号运营商")
                editRow("IMEI", AboutInfo.groupedIMEI(AboutInfo.imei), key: "主号IMEI")
                editRow("ICCID", AboutInfo.iccid, key: "主号ICCID")
            }

            Section("副卡") {
                editRow("网络", carriers[1], key: "副号网络")
                editRow("运营商", carrierLabel(1), key: "副号运营商")
                editRow("IMEI2", AboutInfo.groupedIMEI(AboutInfo.imei2), key: "副号IMEI")
                editRow("ICCID", AboutInfo.iccid2, key: "副号ICCID")
            }
        } else {
            Section("主卡") {
                editRow("网络", carriers.first ?? "0", key: "SIM网络")
                editRow("运营商", carrierLabel(0), key: "SIM运营商")
                editRow("IMEI", AboutInfo.groupedIMEI(AboutInfo.imei), key: "SIMIMEI")
                editRow("ICCID", AboutInfo.iccid, key: "SIMICCID")
            }
        }
    }

    private func carrierLabel(_ index: Int) -> String {
        guard carriers.count > index else { return "0" }
        return "\(carriers[index]) \(AboutInfo.carrierVersion)"
    }

    // MARK: - 保修

    private var warrantyDateText: String {
        overrides[warrantyDateKey] ?? AboutInfo.warrantyDate(active: warrantyActive)
    }

    private func setWarrantyActive(_ active: Bool) {
        warrantyActive = active
        UserDefaults.standard.set(active, forKey: "about.warrantyActive")
        let manual = UserDefaults.standard.bool(forKey: "about.warrantyDateManual")
        if !manual {
            overrides[warrantyDateKey] = AboutInfo.warrantyDate(active: active)
            AboutOverrides.save(overrides)
        }
    }

    private func setWarrantyDate(_ text: String) {
        overrides[warrantyDateKey] = text
        AboutOverrides.save(overrides)
        UserDefaults.standard.set(true, forKey: "about.warrantyDateManual")
    }

    private func ensureWarrantyDate() {
        if let existing = overrides[warrantyDateKey], !existing.contains("年") { return }
        overrides[warrantyDateKey] = AboutInfo.warrantyDate(active: warrantyActive)
        AboutOverrides.save(overrides)
    }

    // MARK: - 行

    private func rowView(_ title: String, _ value: String, chevron: Bool) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 17))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(minHeight: RowMetrics.height)
    }

    private func editRow(_ title: String, _ defaultValue: String, key: String? = nil, chevron: Bool = false) -> some View {
        let storageKey = key ?? title
        let value = overrides[storageKey] ?? defaultValue
        return Button {
            editTarget = EditTarget(key: storageKey, title: title, defaultValue: defaultValue)
        } label: {
            rowView(title, value, chevron: chevron)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .settingRowLayout(separatorLeading: 0)
        .contextMenu {
            Button {
                UIPasteboard.general.string = value
            } label: {
                Label("拷贝", systemImage: "doc.on.doc")
            }
        }
    }

    private func editBinding(_ target: EditTarget) -> Binding<String> {
        Binding(
            get: { overrides[target.key] ?? target.defaultValue },
            set: { newValue in
                overrides[target.key] = newValue
                AboutOverrides.save(overrides)
            }
        )
    }
}

private struct EditTarget: Identifiable, Hashable {
    var id: String { key }
    let key: String
    let title: String
    let defaultValue: String
}

/// 修改页：只有返回、标题和输入框，进入即弹键盘，回车保存并退出
struct EditValueView: View {
    let title: String
    @Binding var text: String

    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            HStack(spacing: 8) {
                TextField(title, text: $text)
                    .font(.system(size: 17))
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit { dismiss() }

                if !text.isEmpty {
                    Button {
                        text = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 17))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(minHeight: RowMetrics.height)
            .settingRowLayout(separatorLeading: 0)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            try? await Task.sleep(nanoseconds: 350_000_000)
            focused = true
        }
    }
}

/// 保修详情：开关状态 + 到期日期
struct WarrantyView: View {
    @Binding var active: Bool
    @Binding var dateText: String

    @State private var editing = false
    @State private var draft = ""

    var body: some View {
        List {
            Section {
                Toggle("有限保修", isOn: $active)
            }

            Section {
                Button {
                    draft = dateText
                    editing = true
                } label: {
                    HStack(spacing: 8) {
                        Text("到期日期")
                            .font(.system(size: 17))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 8)
                        Text(dateText)
                            .font(.system(size: 17))
                            .foregroundStyle(.secondary)
                    }
                    .frame(minHeight: RowMetrics.height)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .settingRowLayout(separatorLeading: 0)
            }
        }
        .navigationTitle("保修")
        .navigationBarTitleDisplayMode(.inline)
        .alert("修改到期日期", isPresented: $editing) {
            TextField("", text: $draft)
            Button("保存") { dateText = draft }
            Button("取消", role: .cancel) {}
        }
    }
}

/// 证书信任设置
struct CertificateTrustView: View {
    @AppStorage("trust.g3") private var trustG3 = false
    @AppStorage("trust.g2") private var trustG2 = false

    var body: some View {
        List {
            Section {
                Toggle("Apple Root CA - G3", isOn: $trustG3)
                Toggle("Apple Root CA - G2", isOn: $trustG2)
            }
        }
        .navigationTitle("证书信任设置")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// 首次进入的公告：只显示一次，关闭按钮 3 秒后才可点
struct AnnouncementView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var countdown = 3

    var body: some View {
        VStack(spacing: 22) {
            Text("公告")
                .font(.system(size: 20, weight: .semibold))

            Text("此软件仅供娱乐 请勿用于诈骗和装大户😂\n官方群：210122716")
                .font(.system(size: 17))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 10) {
                Button {
                    if let url = URL(string: "https://qm.qq.com/q/WVEPSkVrKS") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text("进入交友群")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    if let url = URL(string: "https://6778.top") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Text("进入官网")
                        .font(.system(size: 16))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                }
                .buttonStyle(.bordered)

                Button {
                    dismiss()
                } label: {
                    Text(countdown > 0 ? "关闭（\(countdown)）" : "关闭")
                        .font(.system(size: 16))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                }
                .buttonStyle(.bordered)
                .disabled(countdown > 0)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 22)
        .presentationDetents([.height(360)])
        .interactiveDismissDisabled(true)
        .task {
            while countdown > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                countdown -= 1
            }
        }
    }
}

/// 型号行的两种叫法：老机型统一叫「型号号码」，部分机型叫「型号」并显示监管编号
enum ModelStyle: String, CaseIterable, Identifiable {
    case number
    case model

    var id: String { rawValue }

    var title: String {
        switch self {
        case .number: return "型号号码"
        case .model: return "型号"
        }
    }

    var detail: String {
        switch self {
        case .number: return "显示 M…CH/A 这种型号号码"
        case .model: return "显示 A3xxx 这种监管机型编号"
        }
    }
}

/// 选「型号号码」还是「型号」
struct ModelStyleView: View {
    @Binding var styleRaw: String

    var body: some View {
        List {
            ForEach(ModelStyle.allCases) { style in
                Button {
                    styleRaw = style.rawValue
                } label: {
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(style.title)
                                .font(.system(size: 17))
                                .foregroundStyle(.primary)
                            Text(style.detail)
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        if styleRaw == style.rawValue {
                            Image(systemName: "checkmark")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.tint)
                        }
                    }
                    .frame(minHeight: RowMetrics.height)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .settingRowLayout(separatorLeading: 0)
            }
        }
        .navigationTitle("型号显示")
        .navigationBarTitleDisplayMode(.inline)
    }
}
