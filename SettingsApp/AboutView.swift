import SwiftUI
import UIKit

/// 「设置 → 通用 → 关于本机」：点任意一行可改里面的内容，保修那行点进去切换状态和日期
struct AboutView: View {
    @State private var counts = MediaCounts()
    @State private var overrides: [String: String] = AboutOverrides.load()
    @State private var warrantyActive: Bool = UserDefaults.standard.object(forKey: "about.warrantyActive") as? Bool ?? false
    @State private var editingKey: String?
    @State private var editingTitle: String = ""
    @State private var editText = ""

    private var carriers: [String] { AboutInfo.carriers }
    private let warrantyDateKey = "到期日期"

    var body: some View {
        List {
            Section {
                editRow("名称", AboutInfo.deviceName, chevron: true)
                editRow("iOS 版本", AboutInfo.systemVersion, chevron: true)
                editRow("型号名称", AboutInfo.marketingName)
                editRow("型号号码", AboutInfo.modelNumber)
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

            Section("主号") {
                editRow("网络", carriers.first ?? "—", key: "主号网络")
                editRow("运营商", carrierLabel(0), key: "主号运营商")
                editRow("IMEI", AboutInfo.groupedIMEI(AboutInfo.imei), key: "主号IMEI")
                editRow("ICCID", AboutInfo.iccid, key: "主号ICCID")
            }

            Section("副号") {
                editRow("网络", carriers.count > 1 ? carriers[1] : "—", key: "副号网络")
                editRow("运营商", carrierLabel(1), key: "副号运营商")
                editRow("IMEI2", AboutInfo.groupedIMEI(AboutInfo.imei2), key: "副号IMEI")
                editRow("ICCID", AboutInfo.iccid2, key: "副号ICCID")
            }
        }
        .navigationTitle("关于本机")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            counts = await MediaCounts.load()
            ensureWarrantyDate()
        }
        .alert("修改\(editingTitle)", isPresented: editingBinding) {
            TextField("", text: $editText)
            Button("保存") { saveEdit() }
            Button("取消", role: .cancel) { editingKey = nil }
        }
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

    private func carrierLabel(_ index: Int) -> String {
        guard carriers.count > index else { return "—" }
        return "\(carriers[index]) \(AboutInfo.carrierVersion)"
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
            editText = value
            editingTitle = title
            editingKey = storageKey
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

    // MARK: - 编辑

    private var editingBinding: Binding<Bool> {
        Binding(
            get: { editingKey != nil },
            set: { if !$0 { editingKey = nil } }
        )
    }

    private func saveEdit() {
        guard let key = editingKey else { return }
        overrides[key] = editText
        AboutOverrides.save(overrides)
        editingKey = nil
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
