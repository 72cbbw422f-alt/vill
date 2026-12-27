import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var collection: CollectionStore
    let onScan: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 25) {
                        masthead

                        VStack(alignment: .leading, spacing: 8) {
                            Text("EN VÄRLD AV FORM OCH HISTORIA")
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .tracking(2.0)
                                .foregroundStyle(AntiqueTheme.brass)
                            Text("Föremål med\n en historia.")
                                .font(AntiqueTheme.title(38))
                                .foregroundStyle(AntiqueTheme.forest)
                                .fixedSize(horizontal: false, vertical: true)
                                .lineSpacing(-2)
                            Text("Upptäck, dokumentera och bevara det som är värt att minnas.")
                                .font(.system(size: 15, design: .rounded))
                                .foregroundStyle(AntiqueTheme.mutedInk)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.top, 5)

                        Button(action: onScan) {
                            VStack(alignment: .leading, spacing: 20) {
                                HStack(alignment: .center) {
                                    Label("FÖREMÅLSSTUDION", systemImage: "viewfinder")
                                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                                        .tracking(1.7)
                                        .foregroundStyle(AntiqueTheme.parchment.opacity(0.82))
                                    Spacer()
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(AntiqueTheme.brass)
                                        .frame(width: 32, height: 32)
                                        .background(AntiqueTheme.parchment.opacity(0.10), in: Circle())
                                }
                                VStack(alignment: .leading, spacing: 7) {
                                    Text("Ge ditt fynd\nen egen historia.")
                                        .font(AntiqueTheme.title(27))
                                        .lineSpacing(-1)
                                    Text("Fotografera ett föremål och börja utforska dess ursprung.")
                                        .font(.system(size: 13, design: .rounded))
                                        .foregroundStyle(AntiqueTheme.parchment.opacity(0.82))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                HStack(spacing: 9) {
                                    Image(systemName: "camera")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("Börja analysera")
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    Spacer()
                                    Text("01")
                                        .font(.system(size: 10, weight: .medium, design: .rounded).monospacedDigit())
                                        .foregroundStyle(AntiqueTheme.parchment.opacity(0.62))
                                }
                                .foregroundStyle(AntiqueTheme.forest)
                                .padding(.horizontal, 15)
                                .padding(.vertical, 13)
                                .background(AntiqueTheme.parchment, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .foregroundStyle(AntiqueTheme.parchment)
                            .padding(20)
                            .background {
                                ZStack(alignment: .topTrailing) {
                                    LinearGradient(
                                        colors: [AntiqueTheme.forestLight, AntiqueTheme.forest, Color(red: 0.045, green: 0.09, blue: 0.07)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    Circle()
                                        .stroke(AntiqueTheme.brass.opacity(0.18), lineWidth: 1)
                                        .frame(width: 190, height: 190)
                                        .offset(x: 75, y: -92)
                                    Circle()
                                        .stroke(AntiqueTheme.brass.opacity(0.12), lineWidth: 1)
                                        .frame(width: 240, height: 240)
                                        .offset(x: 98, y: -116)
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(AntiqueTheme.brass.opacity(0.55), lineWidth: 1)
                            }
                            .shadow(color: AntiqueTheme.forest.opacity(0.13), radius: 16, x: 0, y: 8)
                        }
                        .buttonStyle(.plain)

                        collectionPreview

                        VStack(alignment: .leading, spacing: 14) {
                            sectionHeading("Så går det till", eyebrow: "TRE STEG")
                            BrassDivider()
                            HomeStep(number: "I", title: "Dokumentera", detail: "Fotografera hela föremålet, märkningar och detaljer.")
                            HomeStep(number: "II", title: "Undersök", detail: "Leta efter tillverkare, material, ålder och ursprung.")
                            HomeStep(number: "III", title: "Jämför värdet", detail: "Väg uppskattningar mot verkliga auktionsresultat.")
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            sectionHeading("Vår ledstjärna", eyebrow: "KÄLLKRITIK")
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "book.closed")
                                    .font(.system(size: 20, weight: .light))
                                    .foregroundStyle(AntiqueTheme.brass)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Kunskap före tvärsäkerhet.")
                                        .font(.system(size: 16, design: .serif).italic())
                                        .foregroundStyle(AntiqueTheme.forest)
                                    Text("Vi ska alltid skilja verifierade uppgifter från AI-förslag, uppskattningar och obekräftade ledtrådar.")
                                        .font(.system(size: 13, design: .serif))
                                        .foregroundStyle(AntiqueTheme.mutedInk)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AntiqueTheme.parchment.opacity(0.72))
                            .overlay(alignment: .leading) {
                                Rectangle().fill(AntiqueTheme.brass).frame(width: 2)
                            }
                        }

                        HStack {
                            Spacer()
                            Text("✦  ANTIKSPANAREN  ✦")
                                .font(.system(size: 9, weight: .medium, design: .serif))
                                .tracking(2)
                                .foregroundStyle(AntiqueTheme.brass)
                            Spacer()
                        }
                        .padding(.top, 4)
                        .padding(.bottom, 24)
                    }
                    .padding(.horizontal, 22)
                }
                .safeAreaPadding(.bottom, 82)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var recentItems: [SavedAntique] {
        Array(collection.items.sorted { $0.createdAt > $1.createdAt }.prefix(2))
    }

    private var collectionPreview: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .firstTextBaseline) {
                sectionHeading("Ur din samling", eyebrow: "SENAST TILLAGDA")
                Spacer()
                Text("\(collection.items.count) SPARADE")
                    .font(.system(size: 9, weight: .semibold, design: .serif))
                    .tracking(1)
                    .foregroundStyle(AntiqueTheme.brass)
            }

            if let loadError = collection.loadError {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 21, weight: .light))
                        .foregroundStyle(AntiqueTheme.brass)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Samlingen kunde inte läsas.")
                            .font(.system(size: 16, design: .serif))
                            .foregroundStyle(AntiqueTheme.forest)
                        Text(loadError)
                            .font(.system(size: 12, design: .serif))
                            .foregroundStyle(AntiqueTheme.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AntiqueTheme.parchment.opacity(0.72))
                .overlay(alignment: .leading) {
                    Rectangle().fill(AntiqueTheme.brass).frame(width: 2)
                }
            } else if collection.items.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "books.vertical")
                        .font(.system(size: 21, weight: .light))
                        .foregroundStyle(AntiqueTheme.brass)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Din samling börjar här.")
                            .font(.system(size: 16, design: .serif))
                            .foregroundStyle(AntiqueTheme.forest)
                        Text("Spara det första föremålet så visas det här, tillsammans med dina senaste dokumentationer.")
                            .font(.system(size: 13, design: .serif))
                            .foregroundStyle(AntiqueTheme.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AntiqueTheme.parchment.opacity(0.72))
                .overlay(alignment: .leading) {
                    Rectangle().fill(AntiqueTheme.brass).frame(width: 2)
                }
            } else {
                ForEach(recentItems) { item in
                    NavigationLink {
                        AntiqueDetailView(item: item)
                    } label: {
                        HStack(spacing: 13) {
                            Group {
                                if let savedImage = collection.image(for: item) {
                                    Image(uiImage: savedImage)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    ZStack {
                                        AntiqueTheme.parchment
                                        Image(systemName: "photo")
                                            .foregroundStyle(AntiqueTheme.brass)
                                    }
                                }
                            }
                            .frame(width: 72, height: 76)
                            .clipped()
                            .overlay(Rectangle().stroke(AntiqueTheme.brass.opacity(0.5), lineWidth: 1))

                            VStack(alignment: .leading, spacing: 5) {
                                Text(item.title.isEmpty ? "Namnlöst föremål" : item.title)
                                    .font(AntiqueTheme.title(19))
                                    .foregroundStyle(AntiqueTheme.forest)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                if !item.maker.isEmpty {
                                    Text(item.maker)
                                        .font(.system(size: 12, design: .serif))
                                        .foregroundStyle(AntiqueTheme.walnut)
                                        .lineLimit(1)
                                }
                                Text("\(item.allImageFileNames.count) bilder · \(item.evidence.count) prisreferenser")
                                    .font(.system(size: 10, design: .serif))
                                    .foregroundStyle(AntiqueTheme.mutedInk)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(AntiqueTheme.brass)
                        }
                        .padding(10)
                        .background(AntiqueTheme.paper.opacity(0.88))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.28), lineWidth: 1))
                        .contentShape(Rectangle())
                        .accessibilityElement(children: .combine)
                        .accessibilityHint("Öppnar föremålets dokumentation")
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var masthead: some View {
        HStack(spacing: 10) {
            Image(systemName: "rosette")
                .font(.system(size: 19, weight: .light))
                .foregroundStyle(AntiqueTheme.brass)
            VStack(alignment: .leading, spacing: 2) {
                Text("KURIOSA  •  KONST  •  ANTIKVITETER")
                    .font(.system(size: 9, weight: .semibold, design: .serif))
                    .tracking(1.5)
                    .foregroundStyle(AntiqueTheme.brass)
                Text("EN GUIDE FÖR NYFIKNA SAMLARE")
                    .font(.system(size: 8, design: .serif))
                    .tracking(1.2)
                    .foregroundStyle(AntiqueTheme.mutedInk)
            }
            Spacer()
            Image(systemName: "sparkle")
                .font(.system(size: 14))
                .foregroundStyle(AntiqueTheme.brass.opacity(0.8))
        }
        .padding(.top, 14)
        .padding(.bottom, 12)
        .overlay(alignment: .bottom) { BrassDivider() }
    }

    private func sectionHeading(_ title: String, eyebrow: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(eyebrow)
                .font(.system(size: 9, weight: .semibold, design: .serif))
                .tracking(2)
                .foregroundStyle(AntiqueTheme.brass)
            Text(title)
                .font(AntiqueTheme.title(25))
                .foregroundStyle(AntiqueTheme.forest)
        }
    }
}

private struct HomeStep: View {
    let number: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number)
                .font(.system(size: 17, design: .serif).italic())
                .foregroundStyle(AntiqueTheme.brass)
                .frame(width: 25)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 17, design: .serif))
                    .foregroundStyle(AntiqueTheme.ink)
                Text(detail)
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(AntiqueTheme.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
