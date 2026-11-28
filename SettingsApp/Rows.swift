import SwiftUI

/// 系统「设置」的度量：单行行高 44、图标 29×29 圆角 7、正文 17pt、左右内边距 16。
enum RowMetrics {
    static let height: CGFloat = 44
    static let iconSize: CGFloat = 29
    static let iconCorner: CGFloat = 7
    static let hInset: CGFloat = 16
    static let spacing: CGFloat = 12
    /// 分隔线对齐到文字（图标宽 + 间距）
    static let separatorAfterIcon: CGFloat = iconSize + spacing
}

extension View {
    /// 行高由内容固定，去掉 List 自带的纵向内边距，避免行被撑高
    func settingRowLayout(separatorLeading: CGFloat) -> some View {
        self
            .listRowInsets(EdgeInsets(top: 0, leading: RowMetrics.hInset,
                                      bottom: 0, trailing: RowMetrics.hInset))
            .alignmentGuide(.listRowSeparatorLeading) { _ in separatorLeading }
    }
}

struct IconBadge: View {
    let symbol: String
    let color: Color

    var body: some View {
        RoundedRectangle(cornerRadius: RowMetrics.iconCorner, style: .continuous)
            .fill(color.gradient)
            .frame(width: RowMetrics.iconSize, height: RowMetrics.iconSize)
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
            )
    }
}
