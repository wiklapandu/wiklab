import AppKit
import SwiftUI

struct ClipRowView: View {
    let item: ClipItem
    let index: Int
    let selected: Bool
    let onDelete: () -> Void
    @State private var thumb: NSImage?
    @State private var hover = false

    private static let relative: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter(); f.unitsStyle = .short; return f
    }()

    private var isCode: Bool {
        let t = item.text ?? ""
        return item.kind != .image && (!t.contains(" ") || t.hasPrefix("$") || t.hasPrefix("git "))
    }

    private var tile: (fill: Color, icon: Color, symbol: String) {
        switch item.kind {
        case .text, .richText: (.wkCreamDark, .wkBrown, "text.alignleft")
        case .image: (.wkCoral, .wkInk, "photo")
        case .files: (.wkNavy, .wkCream, "doc")
        case .link: (.wkCreamLight, .wkNavy, "link")
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            tileView
            VStack(alignment: .leading, spacing: 3) {
                Text(item.displayTitle)
                    .font(item.kind == .link || isCode ? .wkMono(14) : .wkUI(14, .medium))
                    .foregroundStyle(selected ? Color.wkCream : Color.wkBrown)
                    .lineLimit(1).truncationMode(item.kind == .link ? .middle : .tail)
                HStack(spacing: 6) {
                    Text(subtitle).font(.wkUI(12)).foregroundStyle(selected ? Color.wkNavySub : Color.wkMuted)
                    if item.isCut { cutBadge }
                }
            }
            Spacer(minLength: 8)
            if hover || selected {
                Button(action: onDelete) {
                    Image(systemName: "trash").font(.system(size: 12, weight: .bold))
                        .foregroundStyle(selected ? Color.wkCream : Color.wkBrown)
                        .frame(width: 26, height: 26).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Remove from history")
                .accessibilityLabel("Remove from history")
            }
            if index < 9 { KeyCap("⌘\(index + 1)", color: selected ? .wkCream : .wkMuted) }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 8).fill(selected ? Color.wkNavy : Color.clear))
        .contentShape(Rectangle())
        .onHover { hover = $0 }
        .task(id: item.imageFileName) {
            guard item.kind == .image, let name = item.imageFileName else { return }
            thumb = await ImageStore.thumbnail(name, maxPoints: 38)
        }
    }

    private var subtitle: String {
        let when = Self.relative.localizedString(for: item.createdAt, relativeTo: .now)
        guard let src = item.sourceAppName else { return when }
        return "\(src) · \(when)"
    }

    private var tileView: some View {
        let t = tile
        return ZStack {
            RoundedRectangle(cornerRadius: 8).fill(t.fill)
            if let thumb {
                Image(nsImage: thumb).resizable().scaledToFill().frame(width: 38, height: 38)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                Image(systemName: t.symbol).fontWeight(.bold).foregroundStyle(t.icon)
            }
            RoundedRectangle(cornerRadius: 8).strokeBorder(Color.wkBrown, lineWidth: 2)
        }
        .frame(width: 38, height: 38)
    }

    private var cutBadge: some View {
        HStack(spacing: 3) {
            Image(systemName: "scissors").font(.system(size: 9, weight: .bold))
            Text("CUT").font(.wkMono(10, .semibold))
        }
        .foregroundStyle(Color.wkInk)
        .padding(.horizontal, 6).frame(height: 18)
        .background(RoundedRectangle(cornerRadius: 4).fill(Color.wkCoral))
    }
}
