import SwiftUI

struct CollectionView: View {
    @EnvironmentObject private var collection: CollectionStore
    @State private var searchText = ""
    @State private var sortOrder: CollectionSort = .newest
    @State private var collectionFilter: CollectionFilter = .all

    private var filteredItems: [SavedAntique] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return collection.items.filter { item in
            let matchesSearch = query.isEmpty || [
                item.title, item.maker, item.estimatedPeriod, item.materials,
                item.markings, item.provenance, item.notes
            ].contains { $0.localizedCaseInsensitiveContains(query) }

            let matchesFilter: Bool
            switch collectionFilter {
            case .all:
                matchesFilter = true
            case .withEvidence:
                matchesFilter = !item.evidence.isEmpty
            case .needsDetails:
                matchesFilter = item.maker.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || item.estimatedPeriod.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || item.markings.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            return matchesSearch && matchesFilter
        }
    }

    private var emptyResultsTitle: String {
        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Inga föremål matchar sökningen"
        }
        switch collectionFilter {
        case .all:
            return "Inga föremål hittades"
        case .withEvidence:
            return "Inga föremål har prisunderlag ännu"
        case .needsDetails:
            return "Inga föremål behöver kompletteras"
        }
    }

    private var emptyResultsMessage: String {
        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Prova ett annat namn, en tillverkare, ett material eller en märkning."
        }
        switch collectionFilter {
        case .all:
            return "Kontrollera samlingen eller lägg till ett nytt föremål från skannern."
        case .withEvidence:
            return "Lägg till en dokumenterad prisreferens i ett föremåls detaljvy."
        case .needsDetails:
            return "Alla föremål har redan de grunduppgifter som filtret kontrollerar."
        }
    }

    private var estimatedItemCount: Int {
        collection.items.filter {
            !$0.valuationLow.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || !$0.valuationHigh.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.count
    }

    private var realizedSaleCount: Int {
        collection.items.reduce(0) { total, item in
            total + item.evidence.filter { $0.kind == .realizedSale }.count
        }
    }

    private var askingPriceCount: Int {
        collection.items.reduce(0) { total, item in
            total + item.evidence.filter { $0.kind == .askingPrice }.count
        }
    }

    private var sortedItems: [SavedAntique] {
        filteredItems.sorted { lhs, rhs in
            switch sortOrder {
            case .newest:
                return lhs.createdAt > rhs.createdAt
            case .oldest:
                return lhs.createdAt < rhs.createdAt
            case .title:
                return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
            case .maker:
                let comparison = lhs.maker.localizedStandardCompare(rhs.maker)
                return comparison == .orderedSame
                    ? lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
                    : comparison == .orderedAscending
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                if let loadError = collection.loadError {
                    recoveryState(message: loadError)
                } else if collection.items.isEmpty {
                    emptyState
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Din samling")
                                    .font(AntiqueTheme.title(34))
                                    .foregroundStyle(AntiqueTheme.forest)
                                Text("\(collection.items.count) sparade föremål")
                                    .font(.system(size: 13, design: .serif))
                                    .foregroundStyle(AntiqueTheme.mutedInk)
                            }
                            .padding(.top, 25)

                            collectionOverview

                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(AntiqueTheme.brass)
                                TextField("Sök namn, tillverkare, material, märkning …", text: $searchText)
                                    .font(.system(size: 14, design: .serif))
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                if !searchText.isEmpty {
                                    Button {
                                        searchText = ""
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(AntiqueTheme.mutedInk)
                                    }
                                    .accessibilityLabel("Rensa sökning")
                                }
                            }
                            .padding(12)
                            .background(AntiqueTheme.paper)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.28), lineWidth: 1))

                            Picker("Visa samlingen", selection: $collectionFilter) {
                                ForEach(CollectionFilter.allCases) { option in
                                    Text(option.title).tag(option)
                                }
                            }
                            .pickerStyle(.segmented)
                            .tint(AntiqueTheme.forest)
                            .accessibilityLabel("Filtrera samlingen")

                            HStack {
                                Text(searchText.isEmpty
                                     ? "\(sortedItems.count) FÖREMÅL"
                                     : "\(sortedItems.count) TRÄFFAR")
                                    .font(.system(size: 10, weight: .semibold, design: .serif))
                                    .tracking(1.4)
                                    .foregroundStyle(AntiqueTheme.brass)
                                Spacer()
                                Menu {
                                    ForEach(CollectionSort.allCases) { option in
                                        Button {
                                            sortOrder = option
                                        } label: {
                                            if sortOrder == option {
                                                Label(option.title, systemImage: "checkmark")
                                            } else {
                                                Text(option.title)
                                            }
                                        }
                                    }
                                } label: {
                                    Label(sortOrder.title, systemImage: "arrow.up.arrow.down")
                                        .font(.system(size: 12, weight: .medium, design: .serif))
                                        .foregroundStyle(AntiqueTheme.forest)
                                }
                                .accessibilityLabel("Sortera samlingen")
                            }

                            if sortedItems.isEmpty {
                                VStack(spacing: 9) {
                                    Image(systemName: searchText.isEmpty ? "line.3.horizontal.decrease.circle" : "magnifyingglass")
                                        .font(.title2)
                                        .foregroundStyle(AntiqueTheme.brass)
                                    Text(emptyResultsTitle)
                                        .font(AntiqueTheme.title(19))
                                        .foregroundStyle(AntiqueTheme.forest)
                                    Text(emptyResultsMessage)
                                        .font(.system(size: 12, design: .serif))
                                        .foregroundStyle(AntiqueTheme.mutedInk)
                                        .multilineTextAlignment(.center)
                                    if !searchText.isEmpty || collectionFilter != .all {
                                        Button("Rensa sökning och filter") {
                                            searchText = ""
                                            collectionFilter = .all
                                        }
                                        .font(.system(size: 12, weight: .medium, design: .serif))
                                        .foregroundStyle(AntiqueTheme.forest)
                                        .padding(.top, 3)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(22)
                                .background(AntiqueTheme.paper.opacity(0.88))
                                .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.26), lineWidth: 1))
                                .padding(.top, 2)
                            } else {
                                ForEach(sortedItems) { item in
                                    NavigationLink {
                                        AntiqueDetailView(item: item)
                                    } label: {
                                        itemRow(item)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 30)
                    }
                    .safeAreaPadding(.bottom, 82)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var collectionOverview: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 9), GridItem(.flexible(), spacing: 9)], spacing: 9) {
            overviewMetric(title: "Egna uppskattningar", value: estimatedItemCount, detail: "föremål med angivet värde", symbol: "scale.3d")
            overviewMetric(title: "Klubbat slutpris", value: realizedSaleCount, detail: "dokumenterade försäljningar", symbol: "hammer")
            overviewMetric(title: "Begärda priser", value: askingPriceCount, detail: "annonser och utropspriser", symbol: "tag")
            overviewMetric(title: "Prisunderlag", value: collection.items.filter { !$0.evidence.isEmpty }.count, detail: "föremål med källor", symbol: "doc.text.magnifyingglass")
        }
        .accessibilityElement(children: .contain)
    }

    private func overviewMetric(title: String, value: Int, detail: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .foregroundStyle(AntiqueTheme.brass)
                Text(title.uppercased())
                    .tracking(0.8)
                    .foregroundStyle(AntiqueTheme.walnut)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .font(.system(size: 9, weight: .semibold, design: .serif))
            Text("\(value)")
                .font(.system(size: 25, weight: .medium, design: .serif).monospacedDigit())
                .foregroundStyle(AntiqueTheme.forest)
            Text(detail)
                .font(.system(size: 10, design: .serif))
                .foregroundStyle(AntiqueTheme.mutedInk)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AntiqueTheme.paper.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.25), lineWidth: 1))
    }

    private func itemRow(_ item: SavedAntique) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Group {
                if let savedImage = collection.image(for: item) {
                    Image(uiImage: savedImage).resizable().scaledToFill()
                } else {
                    ZStack {
                        AntiqueTheme.parchment
                        Image(systemName: "photo").foregroundStyle(AntiqueTheme.brass)
                    }
                }
            }
            .frame(width: 104, height: 112)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.30), lineWidth: 1))

            VStack(alignment: .leading, spacing: 5) {
                Text(item.title)
                    .font(AntiqueTheme.title(20))
                    .foregroundStyle(AntiqueTheme.forest)
                if !item.maker.isEmpty {
                    Text(item.maker)
                        .font(.system(size: 13, design: .serif))
                        .foregroundStyle(AntiqueTheme.walnut)
                }
                if !item.purchasePrice.isEmpty {
                    Text("Inköpspris: \(item.purchasePrice) kr")
                        .font(.system(size: 12, design: .serif))
                        .foregroundStyle(AntiqueTheme.mutedInk)
                }
                HStack(spacing: 5) {
                    Image(systemName: "photo")
                    Text("\(item.allImageFileNames.count) bilder")
                    Text("·")
                    Text("\(item.evidence.count) prisreferenser")
                }
                .font(.system(size: 10, design: .serif))
                .foregroundStyle(AntiqueTheme.brass)
                Text(item.createdAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.system(size: 10, design: .serif))
                    .foregroundStyle(AntiqueTheme.mutedInk)
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(AntiqueTheme.brass)
                .padding(.top, 5)
        }
        .padding(13)
        .background(AntiqueTheme.paper.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.28), lineWidth: 1))
    }

    private func recoveryState(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.doc")
                .font(.system(size: 42, weight: .ultraLight))
                .foregroundStyle(AntiqueTheme.brass)
            Text("Samlingen är skyddad")
                .font(AntiqueTheme.title(27))
                .foregroundStyle(AntiqueTheme.forest)
            BrassDivider().padding(.horizontal, 35)
            Text(message)
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(AntiqueTheme.mutedInk)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
            Text("Stäng inte av eller installera om appen innan datafilen har undersökts.")
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundStyle(AntiqueTheme.walnut)
                .multilineTextAlignment(.center)
                .padding(.top, 4)
        }
        .padding(28)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "books.vertical")
                .font(.system(size: 42, weight: .ultraLight))
                .foregroundStyle(AntiqueTheme.brass)
            Text("Din samling")
                .font(AntiqueTheme.title(31))
                .foregroundStyle(AntiqueTheme.forest)
            Text("En personlig katalog över dina upptäckter.")
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(AntiqueTheme.mutedInk)
                .multilineTextAlignment(.center)
            BrassDivider().padding(.horizontal, 35)
            Text("Här börjar din samling")
                .font(.system(size: 19, design: .serif))
                .foregroundStyle(AntiqueTheme.walnut)
            Text("Spara ett föremål från skannern så dyker det upp här med bild, anteckningar och inköpspris.")
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(AntiqueTheme.mutedInk)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 26)
            Text("INGA FÖREMÅL SPARADE ÄNNU")
                .font(.system(size: 9, weight: .medium, design: .serif))
                .tracking(1.8)
                .foregroundStyle(AntiqueTheme.brass)
                .padding(.top, 8)
        }
        .padding(28)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
private enum CollectionFilter: String, CaseIterable, Identifiable {
    case all
    case withEvidence
    case needsDetails

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Alla"
        case .withEvidence: return "Prisunderlag"
        case .needsDetails: return "Komplettera"
        }
    }
}

private enum CollectionSort: String, CaseIterable, Identifiable {
    case newest
    case oldest
    case title
    case maker

    var id: String { rawValue }

    var title: String {
        switch self {
        case .newest: return "Nyast först"
        case .oldest: return "Äldst först"
        case .title: return "Namn A–Ö"
        case .maker: return "Tillverkare A–Ö"
        }
    }
}
