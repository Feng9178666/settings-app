import SwiftUI
import UIKit

/// 与系统「设置 → 通用 → 关于本机」一致的页面
struct AboutView: View {
    @State private var counts = MediaCounts()
    @State private var showRegulatoryModel = false

    var body: some View {
        List {
            Section {
                KeyValueRow(key: "名称", value: AboutInfo.deviceName)
                KeyValueRow(key: "iOS 版本", value: AboutInfo.systemVersion)
                KeyValueRow(key: "型号名称", value: AboutInfo.marketingName)
                tapRow("型号号码", showRegulatoryModel ? AboutInfo.regulatoryModel : AboutInfo.modelNumber) {
                    showRegulatoryModel.toggle()
                }
                copyRow("序列号", AboutInfo.serialNumber)
                if let carrier = AboutInfo.carrierName {
                    KeyValueRow(key: "载波", value: carrier)
                }
                if let network = AboutInfo.networkType {
                    KeyValueRow(key: "网络", value: network)
                }
            }

            Section {
                KeyValueRow(key: "歌曲", value: counts.songs)
                KeyValueRow(key: "视频", value: counts.videos)
                KeyValueRow(key: "照片", value: counts.photos)
                KeyValueRow(key: "应用程序", value: AboutInfo.applicationsCount)
                KeyValueRow(key: "容量", value: AboutInfo.capacity)
                KeyValueRow(key: "可用容量", value: AboutInfo.availableCapacity)
            }

            Section {
                copyRow("无线局域网地址", AboutInfo.wifiAddress)
                copyRow("蓝牙", AboutInfo.bluetoothAddress)
                KeyValueRow(key: "调制解调器固件", value: AboutInfo.modemFirmware)
                copyRow("SEID", AboutInfo.seid)
            }

            Section {
                copyRow("IMEI", AboutInfo.imei)
                copyRow("IMEI2", AboutInfo.imei2)
                copyRow("MEID", AboutInfo.meid)
                copyRow("EID", AboutInfo.eid)
            }
        }
        .navigationTitle("关于本机")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            counts = await MediaCounts.load()
        }
    }

    // MARK: - 行

    private func baseRow(_ key: String, _ value: String) -> some View {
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

    private func tapRow(_ key: String, _ value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            baseRow(key, value)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .settingRowLayout(separatorLeading: 0)
    }

    private func copyRow(_ key: String, _ value: String) -> some View {
        baseRow(key, value)
            .contentShape(Rectangle())
            .contextMenu {
                Button {
                    UIPasteboard.general.string = value
                } label: {
                    Label("拷贝", systemImage: "doc.on.doc")
                }
            }
            .settingRowLayout(separatorLeading: 0)
    }
}
