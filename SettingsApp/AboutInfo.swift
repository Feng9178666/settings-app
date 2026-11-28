import Foundation
import UIKit
import Darwin
import CoreTelephony
import Photos
import MediaPlayer

// MARK: - MobileGestalt（系统内部查询，读不到时返回 nil）

enum MGestalt {
    private typealias AnswerFn = @convention(c) (CFString) -> Unmanaged<CFTypeRef>?

    private static let handle: UnsafeMutableRawPointer? = dlopen("/usr/lib/libMobileGestalt.dylib", RTLD_NOW)

    private static let answerFn: AnswerFn? = {
        guard let handle, let symbol = dlsym(handle, "MGCopyAnswer") else { return nil }
        return unsafeBitCast(symbol, to: AnswerFn.self)
    }()

    static func answer(_ keys: [String]) -> String? {
        guard let answerFn else { return nil }
        for key in keys {
            guard let value = answerFn(key as CFString)?.takeRetainedValue() else { continue }
            if let text = value as? String {
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            } else if let number = value as? NSNumber {
                return number.stringValue
            } else if let data = value as? Data, !data.isEmpty {
                return data.map { String(format: "%02X", $0) }.joined()
            }
        }
        return nil
    }

    static func answer(_ keys: String...) -> String? {
        answer(keys)
    }
}

// MARK: - 系统读不到的字段：首次生成后固定下来，保证每次打开一致

enum StableValue {
    private static let ALNUM = "0123456789ABCDEFGHJKLMNPQRSTUVWXYZ"
    private static let HEX = "0123456789ABCDEF"
    private static let DIGITS = "0123456789"

    static func cached(_ key: String, build: () -> String) -> String {
        let storeKey = "about.gen.\(key)"
        if let saved = UserDefaults.standard.string(forKey: storeKey), !saved.isEmpty {
            return saved
        }
        let value = build()
        UserDefaults.standard.set(value, forKey: storeKey)
        return value
    }

    static func alnum(_ count: Int) -> String {
        String((0 ..< count).compactMap { _ in ALNUM.randomElement() })
    }

    static func hex(_ count: Int) -> String {
        String((0 ..< count).compactMap { _ in HEX.randomElement() })
    }

    static func digits(_ count: Int) -> String {
        String((0 ..< count).compactMap { _ in DIGITS.randomElement() })
    }

    /// 苹果设备 MAC 常见前缀 F0:18:98
    static func mac() -> String {
        var parts = ["F0", "18", "98"]
        for _ in 0 ..< 3 {
            parts.append(String((0 ..< 2).compactMap { _ in HEX.randomElement() }))
        }
        return parts.joined(separator: ":")
    }

    /// IMEI 校验位（Luhn）
    static func luhn(_ body: String) -> String {
        var sum = 0
        let digits = body.compactMap { $0.wholeNumberValue }
        for (index, digit) in digits.enumerated() {
            if index % 2 == 1 {
                let doubled = digit * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += digit
            }
        }
        let check = (10 - (sum % 10)) % 10
        return body + String(check)
    }

    static func normalizedMAC(_ raw: String) -> String {
        let clean = raw.replacingOccurrences(of: "-", with: ":")
        if clean.contains(":") { return clean.uppercased() }
        let hexOnly = clean.filter { $0.isHexDigit }
        guard hexOnly.count == 12 else { return clean.uppercased() }
        var parts: [String] = []
        var index = hexOnly.startIndex
        for _ in 0 ..< 6 {
            let end = hexOnly.index(index, offsetBy: 2)
            parts.append(String(hexOnly[index ..< end]).uppercased())
            index = end
        }
        return parts.joined(separator: ":")
    }
}

// MARK: - 关于本机数据

enum AboutInfo {
    /// 系统启动时写入的版本号（如 22G100），对应开发版本 Build
    static var buildNumber: String {
        var size = 0
        guard sysctlbyname("kern.osversion", nil, &size, nil, 0) == 0, size > 0 else { return "" }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("kern.osversion", &buffer, &size, nil, 0) == 0 else { return "" }
        return String(cString: buffer)
    }

    static var deviceName: String { UIDevice.current.name }
    static var systemVersion: String { UIDevice.current.systemVersion }

    static var marketingName: String {
        MGestalt.answer("ArtworkDeviceProductDescription", "MarketingName")
            ?? DeviceInfo.marketingName
    }

    /// 型号号码，如 MU2Q3CH/A
    static var modelNumber: String {
        if let value = MGestalt.answer("PartNumber", "ModelNumber"), value.contains("/") || value.count >= 8 {
            return value
        }
        return StableValue.cached("modelNumber") {
            "M" + StableValue.alnum(4) + "CH/A"
        }
    }

    /// 点一下型号号码显示的监管机型编号，如 A3102
    static var regulatoryModel: String {
        if let value = MGestalt.answer("RegulatoryModelNumber", "RegulatoryModelNumberOverride") {
            return value
        }
        return StableValue.cached("regulatory") {
            "A" + StableValue.digits(4)
        }
    }

    static var serialNumber: String {
        if let value = MGestalt.answer("SerialNumber"), value.count >= 10 {
            return value
        }
        return StableValue.cached("serial") {
            StableValue.alnum(12)
        }
    }

    static var wifiAddress: String {
        if let value = MGestalt.answer("WifiAddress") {
            let mac = StableValue.normalizedMAC(value)
            if mac != "02:00:00:00:00:00", mac != "00:00:00:00:00:00" { return mac }
        }
        return StableValue.cached("wifi") { StableValue.mac() }
    }

    static var bluetoothAddress: String {
        if let value = MGestalt.answer("BluetoothAddress") {
            let mac = StableValue.normalizedMAC(value)
            if mac != "02:00:00:00:00:00", mac != "00:00:00:00:00:00" { return mac }
        }
        return StableValue.cached("bluetooth") { StableValue.mac() }
    }

    static var modemFirmware: String {
        if let value = MGestalt.answer("BasebandFirmwareVersion", "BasebandVersion", "ModemFirmwareVersion"),
           !value.isEmpty {
            return value
        }
        return StableValue.cached("modem") {
            "\(Int.random(in: 2 ... 3)).\(String(format: "%02d", Int.random(in: 0 ... 99))).\(String(format: "%02d", Int.random(in: 0 ... 99)))"
        }
    }

    static var seid: String {
        if let value = MGestalt.answer("SEID", "SecureElementIdentifier"), value.count >= 16 {
            return value
        }
        return StableValue.cached("seid") { StableValue.hex(32) }
    }

    static var imei: String {
        if let value = MGestalt.answer("InternationalMobileEquipmentIdentity"), value.count >= 14 {
            return value
        }
        return StableValue.cached("imei") {
            StableValue.luhn("35" + StableValue.digits(12))
        }
    }

    static var imei2: String {
        if let value = MGestalt.answer("InternationalMobileEquipmentIdentity2"), value.count >= 14 {
            return value
        }
        return StableValue.cached("imei2") {
            StableValue.luhn("35" + StableValue.digits(12))
        }
    }

    static var meid: String {
        if let value = MGestalt.answer("MobileEquipmentIdentity"), value.count >= 14 {
            return value.uppercased()
        }
        return StableValue.cached("meid") {
            StableValue.hex(14)
        }
    }

    static var eid: String {
        if let value = MGestalt.answer("EID", "EmbeddedIdentityDocument"), value.count >= 24 {
            return value
        }
        return StableValue.cached("eid") { StableValue.digits(32) }
    }

    static var applicationsCount: String {
        StableValue.cached("apps") {
            String(Int.random(in: 76 ... 128))
        }
    }

    // MARK: 运营商 / 网络

    /// 主号、副号运营商名称
    static var carriers: [String] {
        let info = CTTelephonyNetworkInfo()
        let providers = info.serviceSubscriberCellularProviders ?? [:]
        var names: [String] = []
        for name in providers.values.compactMap({ $0.carrierName }) where !names.contains(name) {
            names.append(name)
        }
        return names
    }

    static var networkType: String? {
        let info = CTTelephonyNetworkInfo()
        guard let tech = info.serviceCurrentRadioAccessTechnology?.values.first else { return nil }
        switch tech {
        case CTRadioAccessTechnologyNR, CTRadioAccessTechnologyNRNSA: return "5G"
        case CTRadioAccessTechnologyLTE: return "LTE"
        case CTRadioAccessTechnologyWCDMA,
             CTRadioAccessTechnologyHSDPA,
             CTRadioAccessTechnologyHSUPA: return "3G"
        case CTRadioAccessTechnologyEdge,
             CTRadioAccessTechnologyGPRS: return "E"
        default: return nil
        }
    }

    // MARK: 容量

    static var capacity: String {
        let total = DeviceInfo.storage.total
        guard total > 0 else { return "—" }
        let gb = Double(total) / 1_000_000_000
        let rounded = (gb).rounded()
        if abs(gb - rounded) < 4 {
            return "\(Int(rounded)) GB"
        }
        return String(format: "%.0f GB", gb)
    }

    static var availableCapacity: String {
        let free = DeviceInfo.storage.free
        guard free > 0 else { return "—" }
        let gb = Double(free) / 1_000_000_000
        return String(format: "%.1f GB", gb)
    }

    /// ICCID（SIM 卡号）
    static var iccid: String {
        if let value = MGestalt.answer("ICCID", "IntegratedCircuitCardIdentifier"), value.count >= 18 {
            return value
        }
        return StableValue.cached("iccid") { "8986" + StableValue.digits(16) }
    }

    /// 副卡 ICCID
    static var iccid2: String {
        if let value = MGestalt.answer("ICCID2", "IntegratedCircuitCardIdentifier2"), value.count >= 18 {
            return value
        }
        return StableValue.cached("iccid2") { "8986" + StableValue.digits(16) }
    }

    /// 运营商版本号
    static var carrierVersion: String {
        if let value = MGestalt.answer("CarrierBundleVersion", "CarrierVersion") { return value }
        return StableValue.cached("carrierVersion") { "\(Int.random(in: 60 ... 80)).0" }
    }

    /// 运营商锁状态
    static var carrierLock: String {
        if let value = MGestalt.answer("CarrierLock"), value.count < 20 { return value }
        return "无 SIM 卡限制"
    }

    /// IMEI 分组显示：35 945633 438869 2
    static func groupedIMEI(_ raw: String) -> String {
        let digits = raw.filter { $0.isNumber }
        guard digits.count == 15 else { return raw }
        let d = Array(digits)
        func part(_ from: Int, _ to: Int) -> String { String(d[from..<to]) }
        return "\(part(0, 2)) \(part(2, 8)) \(part(8, 14)) \(part(14, 15))"
    }

    // MARK: 保修

    /// 有保修时给一年后的日期，已过期给一年前的日期
    static func warrantyDate(active: Bool) -> String {
        let years = active ? 1 : -1
        let date = Calendar.current.date(byAdding: .year, value: years, to: Date()) ?? Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日"
        return formatter.string(from: date)
    }

    static func formatted(_ count: Int) -> String {
        NumberFormatter.localizedString(from: NSNumber(value: count), number: .decimal)
    }
}

// MARK: - 歌曲 / 视频 / 照片统计（需要相册与媒体库权限）

struct MediaCounts {
    var songs = "—"
    var videos = "—"
    var photos = "—"

    static func load() async -> MediaCounts {
        var result = MediaCounts()

        var photoStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if photoStatus == .notDetermined {
            photoStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        }
        if photoStatus == .authorized || photoStatus == .limited {
            let images = PHAsset.fetchAssets(with: .image, options: nil).count
            let clips = PHAsset.fetchAssets(with: .video, options: nil).count
            result.photos = AboutInfo.formatted(images)
            result.videos = AboutInfo.formatted(clips)
        }

        var musicStatus = MPMediaLibrary.authorizationStatus()
        if musicStatus == .notDetermined {
            musicStatus = await MPMediaLibrary.requestAuthorization()
        }
        if musicStatus == .authorized {
            result.songs = AboutInfo.formatted(MPMediaQuery.songs().items?.count ?? 0)
        }

        return result
    }
}

// MARK: - 页面上手动改过的值

enum AboutOverrides {
    private static let key = "about.overrides"

    static func load() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    static func save(_ values: [String: String]) {
        UserDefaults.standard.set(values, forKey: key)
    }
}
