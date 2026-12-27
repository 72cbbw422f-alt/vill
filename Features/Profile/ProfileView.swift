import SwiftUI

struct ProfileView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 15) {
                            HStack {
                                Image(systemName: "seal")
                                    .font(.system(size: 22, weight: .light))
                                    .foregroundStyle(AntiqueTheme.brass)
                                Spacer()
                                Text("SEDAN  •  NYFIKENHET  •  KUNSKAP")
                                    .font(.system(size: 8, weight: .semibold, design: .rounded))
                                    .tracking(1.3)
                                    .foregroundStyle(AntiqueTheme.parchment.opacity(0.76))
                            }
                            Text("Om\nAntikspanaren")
                                .font(AntiqueTheme.title(36))
                                .foregroundStyle(AntiqueTheme.parchment)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Ett verktyg för nyfikna samlare och fyndjägare.")
                                .font(.system(size: 14, design: .rounded))
                                .foregroundStyle(AntiqueTheme.parchment.opacity(0.82))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(22)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background {
                            LinearGradient(
                                colors: [AntiqueTheme.forestLight, AntiqueTheme.forest],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.48), lineWidth: 1))
                        .padding(.top, 12)

                        BrassDivider()

                        infoSection("Vårt löfte", body: "Antikspanaren ska hjälpa dig att ställa bättre frågor om föremål – inte låtsas veta sådant som inte går att belägga.")

                        infoSection("Så redovisar vi värde", body: "Begärda priser, auktionshusens värderingar och klubbade slutpriser är olika saker. De ska hållas isär och presenteras med datum och källa.")

                        infoSection("Osäkerhet ska synas", body: "En möjlig identifiering är en ledtråd, inte ett bevis. Skick, proveniens, äkthet och jämförbarhet påverkar alltid bedömningen.")

                        VStack(alignment: .leading, spacing: 7) {
                            Text("ANTIKSPANAREN")
                                .font(.system(size: 10, weight: .semibold, design: .serif))
                                .tracking(2)
                                .foregroundStyle(AntiqueTheme.brass)
                            Text("Ett anrikt auktionshus möter modern teknik.")
                                .font(.system(size: 16, design: .serif).italic())
                                .foregroundStyle(AntiqueTheme.forest)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AntiqueTheme.parchment.opacity(0.82))
                        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .stroke(AntiqueTheme.brass.opacity(0.38), lineWidth: 1)
                        }
                        .padding(.bottom, 25)
                    }
                    .padding(.horizontal, 22)
                }
                .safeAreaPadding(.bottom, 82)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func infoSection(_ title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(AntiqueTheme.title(21))
                .foregroundStyle(AntiqueTheme.forest)
            Text(body)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(AntiqueTheme.mutedInk)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AntiqueTheme.paper.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.23), lineWidth: 1))
    }
}
