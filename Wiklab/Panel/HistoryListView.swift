import SwiftUI

struct HistoryListView: View {
    @Bindable var vm: HistoryViewModel
    let onPaste: (ClipItem) -> Void
    @FocusState private var searchFocused: Bool

    var body: some View {
        let items = vm.items
        VStack(spacing: 0) {
            header
            Rectangle().fill(Color.wkBrown).frame(height: 2)
            search.padding(.top, 14).padding(.horizontal, 16).padding(.bottom, 10)
            chips.padding(.horizontal, 16).padding(.bottom, 12)
            DashedDivider()
            list(items)
            Rectangle().fill(Color.wkBrown).frame(height: 2)
            footer
        }
        .frame(width: 480, height: 600)
        .modifier(RetroCard())
        .frame(width: 488, height: 608, alignment: .topLeading)
        .onChange(of: vm.focusTick) { searchFocused = true }
        .onAppear { searchFocused = true }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "list.clipboard").font(.system(size: 20, weight: .bold)).foregroundStyle(Color.wkBrown)
            Text("Wiklab").font(.wkDisplay(20)).foregroundStyle(Color.wkBrown)
            Spacer()
            Text("\(vm.store.count) clips").font(.wkMono(12, .semibold)).foregroundStyle(Color.wkBrown)
            KeyCap(vm.shortcutText, fill: .wkCoral, color: .wkInk)
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.wkBrown, lineWidth: 2))
        }
        .padding(.horizontal, 14).frame(height: 46).background(Color.wkCream)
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

    private func list(_ items: [ClipItem]) -> some View {
        Group {
            if items.isEmpty {
                VStack(spacing: 6) {
                    Text(vm.store.count == 0 ? "Copy something to get started." : "Nothing matches")
                        .font(.wkDisplay(20).weight(.semibold)).foregroundStyle(Color.wkBrown)
                    if vm.store.count > 0 {
                        Text("Try another word, or clear the filter.").font(.wkUI(13)).foregroundStyle(Color.wkMuted)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                                ClipRowView(item: item, index: i, selected: i == vm.selectedIndex)
                                    .id(item.id)
                                    .onTapGesture(count: 2) { onPaste(item) }
                                    .onTapGesture { vm.selectedIndex = i }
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

    private var footer: some View {
        HStack(spacing: 14) {
            hint("↵", "Paste"); hint("⌘1–9", "Pick"); hint("esc", "Close")
            Spacer()
            Text(vm.toast ?? "\(vm.store.count) of \(Preferences.maxItems)")
                .font(.wkMono(12)).foregroundStyle(Color.wkMuted)
        }
        .padding(.horizontal, 14).frame(height: 40).background(Color.wkCreamDark)
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 5) { KeyCap(key); Text(label).font(.wkUI(12)).foregroundStyle(Color.wkMuted) }
    }
}
