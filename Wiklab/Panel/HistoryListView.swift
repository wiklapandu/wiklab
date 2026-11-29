import SwiftUI

struct HistoryListView: View {
    @Bindable var vm: HistoryViewModel
    let onPaste: (ClipItem) -> Void
    @FocusState private var searchFocused: Bool

    /// Height of everything except the list and the preview image: header, search, chips, dividers, footer,
    /// plus the preview's own divider and padding (22).
    private static let chromeHeight: CGFloat = 225
    private static let minListHeight: CGFloat = 120

    var body: some View {
        let items = vm.items, total = vm.store.count
        GeometryReader { g in
            // The image preview takes up to 200 pt, but only when the list still keeps its minimum height.
            let room = g.size.height - Self.chromeHeight - Self.minListHeight
            let previewName = vm.selected(in: items).flatMap { $0.kind == .image ? $0.imageFileName : nil }
            VStack(spacing: 0) {
                header
                Rectangle().fill(Color.wkBrown).frame(height: 2)
                search.padding(.top, 14).padding(.horizontal, 16).padding(.bottom, 10)
                chips.padding(.horizontal, 16).padding(.bottom, 12)
                DashedDivider()
                list(items, total: total)
                if let previewName, room >= 90 {
                    DashedDivider()
                    ImagePreview(name: previewName).frame(height: min(200, room)).padding(10)
                }
                Rectangle().fill(Color.wkBrown).frame(height: 2)
                footer(total)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(RetroCard())
        // Resize handles: right edge = width, corner = both (the footer handles height).
        .overlay(alignment: .trailing) { WindowDragArea(mode: .resize(width: true, height: false)).frame(width: 6) }
        .overlay(alignment: .bottomTrailing) { WindowDragArea(mode: .resize(width: true, height: true)).frame(width: 16, height: 16) }
        .padding(.trailing, 3).padding(.bottom, 3)   // room for the hard shadow
        .onChange(of: vm.focusTick) { searchFocused = true }
        .onAppear { searchFocused = true }
        .onChange(of: vm.store.revision) { vm.refresh() }
    }

    private var header: some View {
        HStack(spacing: 8) {
            // Everything but the buttons drags the panel (the drag area would swallow button clicks).
            HStack(spacing: 8) {
                Image(systemName: "list.clipboard").font(.system(size: 20, weight: .bold)).foregroundStyle(Color.wkBrown)
                Text("Wiklab").font(.wkDisplay(20)).foregroundStyle(Color.wkBrown)
                Spacer()
                if vm.confirmingClear {
                    Text(verbatim: "Delete all \(vm.store.count)?").font(.wkUI(13, .semibold)).foregroundStyle(Color.wkBrown)
                } else {
                    Text(verbatim: "\(vm.store.count) clips").font(.wkMono(12, .semibold)).foregroundStyle(Color.wkBrown)
                    KeyCap(vm.shortcutText, fill: .wkCoral, color: .wkInk)
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.wkBrown, lineWidth: 2))
                }
            }
            .frame(maxHeight: .infinity)
            .overlay(WindowDragArea(mode: .move))
            if vm.confirmingClear {
                headerButton("Delete", fill: .wkCoral) { vm.clearAll() }
                headerButton("Cancel", fill: .clear) { vm.confirmingClear = false }
            } else if vm.store.count > 0 {
                Button { vm.confirmingClear = true } label: {
                    Image(systemName: "trash").fontWeight(.bold).foregroundStyle(Color.wkBrown)
                        .frame(width: 28, height: 28)
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.wkBrown, lineWidth: 2))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Clear history")
                .accessibilityLabel("Clear history")
            }
        }
        .padding(.horizontal, 14).frame(height: 46).background(Color.wkCream)
    }

    private func headerButton(_ title: String, fill: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.wkUI(12, .semibold)).foregroundStyle(fill == .wkCoral ? Color.wkInk : Color.wkBrown)
                .padding(.horizontal, 10).frame(height: 28)
                .background(RoundedRectangle(cornerRadius: 6).fill(fill))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.wkBrown, lineWidth: 2))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var search: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").fontWeight(.bold).foregroundStyle(Color.wkBrown)
            TextField("Search everything you copied…", text: $vm.query)
                .textFieldStyle(.plain).font(.wkUI(15)).foregroundStyle(Color.wkBrown)
                .focused($searchFocused)
            KeyCap("⌘F", color: .wkMuted)
        }
        .padding(.horizontal, 12).frame(height: 42)
        .modifier(RetroCard(radius: 8, shadow: 3, fill: .wkCreamLight))
        .padding(.trailing, 3).padding(.bottom, 3)
    }

    private var chips: some View {
        HStack(spacing: 8) {
            ForEach(HistoryFilter.allCases, id: \.self) { f in
                let active = vm.filter == f
                Button { vm.filter = f } label: {
                    Text(f.rawValue).font(.wkUI(13, .semibold))
                        .foregroundStyle(active ? Color.wkCream : Color.wkBrown)
                        .padding(.horizontal, 12).frame(height: 30)
                        .background(Capsule().fill(active ? Color.wkBrown : Color.clear))
                        .overlay(Capsule().strokeBorder(Color.wkBrown, lineWidth: 2))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }

    private func list(_ items: [ClipItem], total: Int) -> some View {
        Group {
            if items.isEmpty {
                VStack(spacing: 6) {
                    Text(total == 0 ? "Copy something to get started." : "Nothing matches")
                        .font(.wkDisplay(20).weight(.semibold)).foregroundStyle(Color.wkBrown)
                    if total > 0 {
                        Text("Try another word, or clear the filter.").font(.wkUI(13)).foregroundStyle(Color.wkMuted)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                                ClipRowView(item: item, index: i, selected: i == vm.selectedIndex) { vm.delete(item) }
                                    .id(item.id)
                                    .onTapGesture { vm.selectedIndex = i; onPaste(item) }   // one click pastes
                            }
                        }
                        .padding(8)
                    }
                    .onChange(of: vm.selectedIndex) {
                        if items.indices.contains(vm.selectedIndex) { proxy.scrollTo(items[vm.selectedIndex].id) }
                    }
                }
            }
        }
    }

    private func footer(_ total: Int) -> some View {
        HStack(spacing: 14) {
            // The delete hint drops out when the panel is too narrow for all four.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) { hint("↵", "Paste"); hint("⌘1–9", "Pick"); hint("⌘⌫", "Delete"); hint("esc", "Close") }
                HStack(spacing: 14) { hint("↵", "Paste"); hint("⌘1–9", "Pick"); hint("esc", "Close") }
            }
            Spacer(minLength: 0)
            Text(vm.toast ?? "\(total) of \(Preferences.maxItems)")
                .font(.wkMono(12)).foregroundStyle(Color.wkMuted)
        }
        .padding(.horizontal, 14).frame(height: 40).background(Color.wkCreamDark)
        .overlay(WindowDragArea(mode: .resize(width: false, height: true)))   // drag the footer to change the height
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 5) { KeyCap(key); Text(label).font(.wkUI(12)).foregroundStyle(Color.wkMuted) }
    }
}

/// Large preview of the selected image clip, decoded off the main thread at the size it is shown.
private struct ImagePreview: View {
    let name: String
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8).fill(Color.wkCreamLight)
            if let image {
                Image(nsImage: image).resizable().scaledToFit().padding(6)
            }
            RoundedRectangle(cornerRadius: 8).strokeBorder(Color.wkBrown, lineWidth: 2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityLabel("Image preview")
        .task(id: name) {
            image = nil
            image = await ImageStore.thumbnail(name, maxPoints: 480)
        }
    }
}
