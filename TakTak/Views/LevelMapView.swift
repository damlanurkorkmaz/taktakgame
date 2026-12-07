import SwiftUI

/// Yıldız şekli (5 köşeli).
struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY + rect.height * 0.04)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.48
        var p = Path()
        for i in 0..<10 {
            let r = i.isMultiple(of: 2) ? outer : inner
            let a = -CGFloat.pi / 2 + CGFloat(i) * .pi / 5
            let pt = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

struct StarIcon: View {
    var filled: Bool
    var size: CGFloat = 16

    var body: some View {
        StarShape()
            .fill(filled ? Color.tkYellow : Color(hex: 0x4A3628))
            .overlay(StarShape().stroke(Color.tkOutline, style: StrokeStyle(lineWidth: max(1, size * 0.08), lineJoin: .round)))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct LevelMapView: View {
    @EnvironmentObject private var store: GameStore
    var onBack: () -> Void
    var onSelect: (Int) -> Void

    @State private var chestPrizes: [ChestPrize]?
    private let rowH: CGFloat = 96
    private let nodeH: CGFloat = 112
    /// Bölüm tabelası için iki bölüm arasına eklenen boşluk
    private let chapterGap: CGFloat = 80

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 24)
                .padding(.top, 12)

            GeometryReader { geo in
                let w = geo.size.width
                let total = CGFloat(Level.count) * rowH + CGFloat(Chapter.all.count - 1) * chapterGap + 110
                let h = geo.size.height
                // Sıradaki seviyenin ekranın ortasına geleceği başlangıç noktası.
                // defaultScrollAnchor içeriğin y oranını görünümün aynı oranıyla hizalar;
                // ortalamak için oran = (nokta - yarım ekran) / (içerik - ekran).
                let target = point(store.currentLevel, width: w, total: total).y
                let range = max(1, total - h)
                let fraction = min(1, max(0, (target - h / 2) / range))
                ScrollView(showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        trail(width: w, total: total)
                        ForEach(Chapter.all.dropFirst(), id: \.number) { chapter in
                            // Bölüm tabelası: önceki bölümün son seviyesiyle yenisinin ilki arasında
                            let y = (point(chapter.range.lowerBound, width: w, total: total).y
                                     + point(chapter.range.lowerBound - 1, width: w, total: total).y) / 2
                            chapterSign(chapter)
                                .frame(width: w, height: 40)
                                .padding(.top, max(0, y - 20))
                        }
                        ForEach(Level.all) { level in
                            let pt = point(level.number, width: w, total: total)
                            node(level)
                                .frame(width: 120, height: nodeH)
                                .padding(.leading, max(0, pt.x - 60))
                                .padding(.top, max(0, pt.y - nodeH / 2))
                        }
                    }
                    .frame(width: w, height: total, alignment: .topLeading)
                }
                .defaultScrollAnchor(UnitPoint(x: 0.5, y: fraction))
                .id("map-\(store.currentLevel)-\(Int(h))")
            }

            footer
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
        }
        .foregroundStyle(Color.tkCream)
        .background(Color.tkBg.ignoresSafeArea())
        .overlay {
            if let prizes = chestPrizes {
                ChestOpenView(title: L("YILDIZ SANDIĞI", "STAR CHEST"), prizes: prizes) {
                    withAnimation(.easeOut(duration: 0.2)) { chestPrizes = nil }
                }
                .transition(.opacity)
            }
        }
    }

    // MARK: - Üst kısım

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Button(action: onBack) {
                    IconSquare(systemName: "chevron.left")
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(L("Ana menü", "Main menu"))
                Spacer()
                HStack(spacing: 6) {
                    StarIcon(filled: true, size: 20)
                    Text("\(store.totalStars)")
                        .font(TKFont.black(16))
                        .monospacedDigit()
                }
                .padding(.leading, 10)
                .padding(.trailing, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.tkPanel))
                .accessibilityElement(children: .combine)
                .accessibilityLabel(L("\(store.totalStars) yıldız", "\(store.totalStars) stars"))
                CoinPill(text: store.coins.tk, iconSize: 20)
            }
            VStack(spacing: 0) {
                let chapter = Chapter.of(store.currentLevel)
                Text(chapter.label)
                    .font(TKFont.extraBold(13))
                    .tracking(2)
                    .foregroundStyle(Color.tkMuted)
                DisplayTitle(text: chapter.title, size: 34, depth: 4)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
    }

    // MARK: - Yol ve düğümler

    private func point(_ n: Int, width: CGFloat, total: CGFloat) -> CGPoint {
        let amp = min(100, width * 0.26)
        let x = width / 2 + amp * CGFloat(sin(Double(n - 1) * 1.15))
        let y = total - 70 - CGFloat(n - 1) * rowH - CGFloat((n - 1) / Chapter.size) * chapterGap
        return CGPoint(x: x, y: y)
    }

    private func chapterSign(_ chapter: Chapter) -> some View {
        let open = store.isLevelOpen(chapter.range.lowerBound)
        return HStack(spacing: 8) {
            Image(systemName: open ? "flag.fill" : "lock.fill")
                .font(.system(size: 13, weight: .black))
            Text("\(chapter.label) · \(chapter.title)")
                .font(TKFont.black(13))
                .tracking(1)
        }
        .foregroundStyle(open ? Color.tkYellow : Color.tkMuted)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Capsule().fill(Color.tkPanel))
        .overlay(Capsule().strokeBorder(open ? Color.tkYellow.opacity(0.6) : Color.tkPanelLine, lineWidth: 2))
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }

    private func trail(width: CGFloat, total: CGFloat) -> some View {
        let current = store.currentLevel
        let done = Path { p in
            for n in 1...current {
                let pt = point(n, width: width, total: total)
                if n == 1 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
        let todo = Path { p in
            for n in current...Level.count {
                let pt = point(n, width: width, total: total)
                if n == current { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
        return ZStack {
            todo.stroke(Color.tkPanelHi, style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round, dash: [2, 14]))
            done.stroke(Color(hex: 0xC98A4B), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
        }
        .frame(width: width, height: total)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func node(_ level: Level) -> some View {
        let n = level.number
        let stars = store.stars(for: n)
        let isCurrent = n == store.unlockedLevel
        let isOpen = store.isLevelOpen(n)

        Button { onSelect(n) } label: {
            VStack(spacing: 6) {
                if isCurrent {
                    Text("\(n)")
                        .font(TKFont.display(34))
                        .foregroundStyle(Color.tkBg)
                        .frame(width: 78, height: 78)
                        .background(Circle().fill(Color.tkYellow))
                        .background(Circle().fill(Color.tkYellowShadow).offset(y: 6))
                        .background(Circle().fill(Color.tkYellow.opacity(0.18)).frame(width: 98, height: 98))
                    capsule(level.isBoss ? L("PATRON", "BOSS") : L("SIRADAKİ", "NEXT"), fill: level.isBoss ? Color(hex: 0xE0503F) : .tkCream,
                            text: level.isBoss ? .tkCream : .tkBg)
                } else if isOpen {
                    Text("\(n)")
                        .font(TKFont.display(26))
                        .foregroundStyle(Color.tkYellow)
                        .frame(width: 58, height: 58)
                        .background(Circle().fill(Color.tkPanel))
                        .overlay(Circle().strokeBorder(level.isBoss ? Color(hex: 0xE0503F) : Color(hex: 0xC98A4B), lineWidth: 3))
                        .background(Circle().fill(Color.tkOutline).offset(y: 5))
                    HStack(spacing: 1) {
                        ForEach(0..<3, id: \.self) { i in
                            StarIcon(filled: i < stars, size: 16)
                        }
                    }
                } else if level.isBoss {
                    VStack(spacing: 0) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 22, weight: .bold))
                        Text("\(n)")
                            .font(TKFont.display(16))
                    }
                    .foregroundStyle(Color.tkRed)
                    .frame(width: 70, height: 70)
                    .background(Circle().fill(Color(hex: 0x5A2A20)))
                    .overlay(Circle().strokeBorder(Color(hex: 0xE0503F), lineWidth: 3))
                    .background(Circle().fill(Color.tkOutline).offset(y: 5))
                    capsule(L("PATRON", "BOSS"), fill: Color(hex: 0xE0503F), text: .tkCream)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color(hex: 0x8C7A68))
                        .frame(width: 54, height: 54)
                        .background(Circle().fill(Color(hex: 0x33271F)))
                        .overlay(Circle().strokeBorder(Color.tkPanelHi, lineWidth: 3))
                }
            }
            .frame(width: 120)
        }
        .buttonStyle(PressableStyle())
        .disabled(!isOpen)
        .accessibilityLabel(nodeLabel(level, stars: stars, isCurrent: isCurrent, isOpen: isOpen))
    }

    private func capsule(_ text: String, fill: Color, text textColor: Color) -> some View {
        Text(text)
            .font(TKFont.black(11))
            .tracking(1)
            .foregroundStyle(textColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(Capsule().fill(fill))
    }

    private func nodeLabel(_ level: Level, stars: Int, isCurrent: Bool, isOpen: Bool) -> String {
        var s = L("Seviye \(level.number)", "Level \(level.number)")
        if level.isBoss { s += L(", patron seviyesi", ", boss level") }
        if isCurrent { return s + L(", sıradaki", ", next") }
        if isOpen { return s + L(", \(stars) yıldız", ", \(stars) stars") }
        return s + L(", kilitli", ", locked")
    }

    // MARK: - Alt kısım

    private var footer: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                ChestIcon()
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(L("Sandık", "Chest"))
                            .font(TKFont.black(14))
                        Spacer()
                        Text("\(min(store.chestProgress, GameStore.chestCost)) / \(GameStore.chestCost)")
                            .font(TKFont.black(14))
                            .foregroundStyle(Color.tkYellow)
                            .monospacedDigit()
                    }
                    ProgressBar(fraction: Double(store.chestProgress) / Double(GameStore.chestCost),
                                color: store.chestReady ? .tkGreen : .tkYellow)
                        .frame(height: 12)
                }
                if store.chestReady {
                    Button(action: openChest) {
                        Text(L("AÇ", "OPEN"))
                            .font(TKFont.display(22))
                            .frame(width: 64, height: 44)
                    }
                    .buttonStyle(ChunkyButtonStyle(fill: .tkGreen, shadow: .tkGreenShadow, radius: 14, depth: 5))
                    .frame(width: 64)
                    .accessibilityLabel(L("Sandığı aç", "Open the chest"))
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 70)
            .background(RoundedRectangle(cornerRadius: 20).fill(Color.tkPanel))

            if store.allLevelsDone {
                Text(L("Bütün seviyeleri bitirdin! Sonsuz modda rekor kır.", "You beat every level! Chase a record in Endless."))
                    .font(TKFont.extraBold(15))
                    .foregroundStyle(Color.tkMuted)
                    .multilineTextAlignment(.center)
                    .frame(height: 60)
            } else {
                Button { onSelect(store.currentLevel) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 26, weight: .black))
                        Text(L("SEVİYE \(store.currentLevel)", "LEVEL \(store.currentLevel)"))
                            .font(TKFont.display(34))
                    }
                    .frame(height: 72)
                }
                .buttonStyle(ChunkyButtonStyle())
            }
        }
    }

    private func openChest() {
        let r = store.openChest()
        guard r.coins > 0 else { return }
        var prizes: [ChestPrize] = [.coins(r.coins)]
        if let h = r.hammer { prizes.append(.hammer(h)) }
        Haptics.tap()
        withAnimation(.easeOut(duration: 0.2)) { chestPrizes = prizes }
    }
}

/// Basit dolum çubuğu
struct ProgressBar: View {
    var fraction: Double
    var color: Color = .tkYellow
    var track: Color = .tkBg

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(color)
                    .frame(width: max(0, geo.size.width * CGFloat(min(1, max(0, fraction)))))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Tasarımdaki küçük ahşap sandık
struct ChestIcon: View {
    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(hex: 0xB97A3C))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Color(hex: 0x8A5527)).frame(height: 4)
                }
                .frame(width: 44, height: 24)
                .padding(.top, 14)
            UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 3, bottomTrailingRadius: 3, topTrailingRadius: 9)
                .fill(Color(hex: 0xD99350))
                .frame(width: 48, height: 15)
                .padding(.top, 2)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.tkYellow)
                .frame(width: 10, height: 11)
                .padding(.top, 12)
        }
        .frame(width: 48, height: 40)
        .accessibilityHidden(true)
    }
}
