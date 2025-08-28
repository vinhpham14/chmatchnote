import SwiftUI

enum TabItem: Int, CaseIterable, Identifiable {
    case match
    case live

    var id: Int { rawValue }

    var iconImage: Image {
        switch self {
        case .match: Image(systemName: "soccerball")
        case .live: Image(systemName: "figure.australian.football")
        }
    }
}

struct MainTab: View {
    @State var selectedTab = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.white
                .ignoresSafeArea()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            TabView(selection: $selectedTab) {
                let tab = TabItem(rawValue: selectedTab) ?? .match
                switch tab {
                case .match: ContentView()
                case .live: LiveMatchNoteView()
                }
            }
            .ignoresSafeArea()
            .tabViewStyle(.page)

            RoundedTabBar(index: $selectedTab)
        }
    }
}

fileprivate struct RoundedTabBar: View {
    @Binding var index: Int

    private let itemSize: CGFloat = 56
    private let spacing: CGFloat = 24
    private let inset: CGFloat = 4
    private let imageSize: CGFloat = 24
    private let barWidth: CGFloat = 144
    private let barHeight: CGFloat = 64

    var body: some View {
        ZStack(alignment: .topLeading) {
            Capsule()
                .fill(.white800)
                .frame(width: barWidth, height: barHeight)
                .shadow(color: .black.opacity(0.4), radius: 12, x: 0, y: 0)

            Circle()
                .fill(.white100)
                .frame(width: itemSize, height: itemSize)
                .offset(x: xOffset(for: index), y: inset)
                .animation(.spring(response: 0.35, dampingFraction: 0.85), value: index)

            HStack(spacing: spacing) {
                ForEach(TabItem.allCases) { tab in
                    Button {
                        index = tab.rawValue
                    } label: {
                        let selectedSize = index != tab.rawValue ? imageSize : imageSize * 1.4
                        tab.iconImage
                            .renderingMode(.template)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: selectedSize, height: selectedSize)
                            .frame(width: itemSize, height: itemSize)
                            .foregroundColor(index == tab.rawValue ? .black : .white300)
                    }
                }
            }
            .padding(.horizontal, inset)
            .padding(.vertical, inset)
        }
    }

    private func xOffset(for index: Int) -> CGFloat {
        inset + CGFloat(index) * (itemSize + spacing)
    }
}

#Preview(body: {
    MainTab(selectedTab: 0)
})
