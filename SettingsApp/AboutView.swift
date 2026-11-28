import SwiftUI
import UIKit

/// 「设置 → 通用 → 关于本机」：点任意一行可改里面的内容，保修那行点一下切换状态
struct AboutView: View {
    @State private var counts = MediaCounts()
    @State private var overrides: [String: String] = AboutOverrides.load()
    @State private var warranty: String = UserDefaults.standard.string(forKey: "about.warranty") ?? "已过期"
    @State private var editingKey: String?
    @State private var editText = ""

    private var carriers: [String] { AboutInfo.carriers }

    private let warrantyDateKey = "到期日期"
    private let warrantyDateManualKey = "about.warrantyDateManual"

    var body: some View {
        List {
            Section {
                editRow("名称", AboutInfo.deviceName)
                editRow("iOS 版本", AboutInfo.systemVersion)
                editRow("型号名称", AboutInfo.marketingName)
                editRow("型号号码", AboutInfo.modelNumber)
                editRow("序列号", AboutInfo.serialNumber)
            }

            Section {
                Button {
                    toggleWarranty()
                } label: {
                    rowView("保修", warranty)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .settingRowLayout(separatorLeading: 0)

                editRow(warrantyDateKey, defaultWarrantyDate)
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
            }

            Section {
                editRow("主号", carriers.first ?? "—")
            }

            Section {
                editRow("副号", carriers.count > 1 ? carriers[1] : "—")
            }

            Section {
                editRow("IMEI", AboutInfo.imei)
                editRow("IMEI2", AboutInfo.imei2)
                editRow("MEID", AboutInfo.meid)
                editRow("EID", AboutInfo.eid)
            }
        }
        .navigationTitle("关于本机")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            counts = await MediaCounts.load()
            ensureWarrantyDate()
        }
        .alert("修改\(editingKey ?? "")", isPresented: editingBinding) {
            TextField("", text: $editText)
            Button("保存") { saveEdit() }
            Button("取消", role: .cancel) { editingKey = nil }
        }
    }

    // MARK: - 保修

    private var defaultWarrantyDate: String {
        overrides[warrantyDateKey] ?? AboutInfo.warrantyDate(active: warranty == "有保修")
    }

    private func toggleWarranty() {
        warranty = (warranty == "有保修") ? "已过期" : "有保修"
        UserDefaults.standard.set(warranty, forKey: "about.warranty")

        let manual = UserDefaults.standard.bool(forKey: warrantyDateManualKey)
        if !manual {
            overrides[warrantyDateKey] = AboutInfo.warrantyDate(active: warranty == "有保修")
            AboutOverrides.save(overrides)
        }
    }

    private func ensureWarrantyDate() {
        if overrides[warrantyDateKey] == nil {
            overrides[warrantyDateKey] = AboutInfo.warrantyDate(active: warranty == "有保修")
            AboutOverrides.save(overrides)
        }
    }

    // MARK: - 行

    private func rowView(_ key: String, _ value: String) -> some View {
        HStack(spacing: 8) {
            Text(key)
                .font(.system(size: 17))
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 17))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
        .frame(minHeight: RowMetrics.height)
    }

    private func editRow(_ key: String, _ defaultValue: String) -> some View {
        let value = overrides[key] ?? defaultValue
        return Button {
            editText = value
            editingKey = key
        } label: {
            rowView(key, value)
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
        if key == warrantyDateKey {
            UserDefaults.standard.set(true, forKey: warrantyDateManualKey)
        }
        editingKey = nil
    }
}
