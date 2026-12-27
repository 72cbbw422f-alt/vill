import SwiftUI
import PhotosUI
import UIKit

struct AntiqueDetailView: View {
    @EnvironmentObject private var collection: CollectionStore
    @Environment(\.dismiss) private var dismiss
    @State private var item: SavedAntique
    @State private var selectedImages: [PhotosPickerItem] = []
    @State private var imageImportGeneration = UUID()
    @State private var showingEvidenceForm = false
    @State private var evidenceToEdit: SavedPriceEvidence?
    @State private var showingDeleteConfirmation = false
    @State private var message: String?
    @State private var exportedPDF: URL?

    init(item: SavedAntique) {
        _item = State(initialValue: item)
    }

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    imageGallery

                    inspectionOverview

                    VStack(alignment: .leading, spacing: 5) {
                        eyebrow("FÖREMÅLSKATALOG")
                        Text(item.title.isEmpty ? "Namnlöst föremål" : item.title)
                            .font(AntiqueTheme.title(30))
                            .foregroundStyle(AntiqueTheme.forest)
                        if !item.maker.isEmpty {
                            Text(item.maker)
                                .font(.system(size: 16, design: .serif).italic())
                                .foregroundStyle(AntiqueTheme.walnut)
                        }
                    }

                    section("Grunduppgifter") {
                        editField("Föremålets namn", text: $item.title)
                        editField("Tillverkare / konstnär", text: $item.maker)
                        editField("Trolig tidsperiod", text: $item.estimatedPeriod)
                        editField("Material", text: $item.materials)
                        editField("Inköpspris (kr)", text: $item.purchasePrice)
                            .keyboardType(.decimalPad)
                        optionalPriceWarning(item.purchasePrice, label: "Inköpspriset")
                    }

                    section("Märkningar och kännetecken") {
                        editArea("Stämplar, signaturer och etiketter", text: $item.markings,
                                 hint: "Beskriv exakt vad som står eller syns …")
                    }

                    section("Skick och proveniens") {
                        editArea("Skick och eventuella skador", text: $item.conditionNotes,
                                 hint: "Sprickor, lagningar, slitage, renoveringar …")
                        editArea("Historik och proveniens", text: $item.provenance,
                                 hint: "Tidigare ägare, inköpsplats, dokumentation …")
                        editArea("Övriga anteckningar", text: $item.notes,
                                 hint: "Mått, detaljer och egna observationer …")
                    }

                    valuationSection

                    messageView
                    saveButton
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
            }
        }
        .navigationTitle("Föremål")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        exportCatalogSheet()
                    } label: {
                        Label("Exportera katalogblad som PDF", systemImage: "doc.richtext")
                    }
                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Label("Radera föremål", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundStyle(AntiqueTheme.forest)
                }
            }
        }
        .sheet(isPresented: Binding(
            get: { exportedPDF != nil },
            set: { if !$0 { exportedPDF = nil } }
        )) {
            if let url = exportedPDF {
                ActivityShareSheet(activityItems: [url])
                    .presentationDetents([.medium, .large])
            }
        }
        .confirmationDialog("Radera föremålet ur samlingen?", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button("Radera", role: .destructive, action: deleteItem)
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("Bilder, anteckningar och prisunderlag tas bort från den här enheten.")
        }
        .sheet(isPresented: $showingEvidenceForm) {
            AddEvidenceSheet { evidence in
                item.evidence.insert(evidence, at: 0)
                save()
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $evidenceToEdit) { evidence in
            AddEvidenceSheet(evidence: evidence) { updated in
                if let index = item.evidence.firstIndex(where: { $0.id == updated.id }) {
                    item.evidence[index] = updated
                    save()
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .onChange(of: selectedImages) { _, newItems in
            let generation = UUID()
            imageImportGeneration = generation
            Task {
                await importSelectedImages(newItems, generation: generation)
            }
        }
    }

    @MainActor
    private func importSelectedImages(_ photos: [PhotosPickerItem], generation: UUID) async {
        var failedImports = 0
        var firstFailure: String?

        for photo in photos {
            guard generation == imageImportGeneration else { return }

            do {
                guard let data = try await photo.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else {
                    failedImports += 1
                    firstFailure = firstFailure ?? "En vald fil innehöll ingen läsbar bild."
                    continue
                }
                guard generation == imageImportGeneration else { return }

                do {
                    try collection.addImage(image, to: item.id)
                    refreshImageReferencesFromCollection()
                } catch {
                    failedImports += 1
                    firstFailure = firstFailure ?? error.localizedDescription
                }
            } catch {
                failedImports += 1
                firstFailure = firstFailure ?? error.localizedDescription
            }
        }

        // An older import must not clear a newer selection in the picker.
        if generation == imageImportGeneration {
            selectedImages = []
            if failedImports == photos.count, failedImports > 0 {
                message = "Ingen av de valda bilderna kunde läggas till. \(firstFailure ?? "Kontrollera bildfilerna och försök igen.")"
            } else if failedImports > 0 {
                message = "\(failedImports) av \(photos.count) bilder kunde inte läggas till. \(firstFailure ?? "Kontrollera bildfilerna.")"
            } else if !photos.isEmpty {
                message = photos.count == 1 ? "Bilden har lagts till." : "\(photos.count) bilder har lagts till."
            }
        }
    }

    private func refreshImageReferencesFromCollection() {
        // Keep unsaved metadata edits in the form. Adding an image changes only
        // the persisted image references, so do not replace the entire draft item.
        let currentID = item.id
        if let refreshedItem = collection.items.first(where: { candidate in
            candidate.id == currentID
        }) {
            item.imageFileName = refreshedItem.imageFileName
            item.additionalImageFileNames = refreshedItem.additionalImageFileNames
        }
    }

    private var inspectionOverview: some View {
        let checks: [(String, Bool)] = [
            ("Föremålets namn", !item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && item.title != "Oidentifierat föremål"),
            ("Tillverkare", !item.maker.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty),
            ("Tidsperiod", !item.estimatedPeriod.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty),
            ("Material", !item.materials.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty),
            ("Märkningar", !item.markings.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty),
            ("Skick", !item.conditionNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty),
            ("Proveniens", !item.provenance.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        ]
        let completed = checks.filter(\.1).count

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("UNDERSÖKNINGENS STATUS")
                    .font(.system(size: 10, weight: .semibold, design: .serif))
                    .tracking(1.2)
                    .foregroundStyle(AntiqueTheme.brass)
                Spacer()
                Text("\(completed) av \(checks.count)")
                    .font(.system(size: 12, weight: .medium, design: .serif).monospacedDigit())
                    .foregroundStyle(AntiqueTheme.forest)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(AntiqueTheme.brass.opacity(0.2))
                    Capsule()
                        .fill(AntiqueTheme.forest)
                        .frame(width: geometry.size.width * CGFloat(completed) / CGFloat(checks.count))
                }
            }
            .frame(height: 5)

            Text(completed == checks.count
                 ? "Grunduppgifterna är dokumenterade. Kontrollera fortfarande uppgifterna mot föremålet och tillförlitliga källor."
                 : "Komplettera gärna de uppgifter som saknas. Lämna hellre ett fält tomt än att ange något du inte vet.")
                .font(.system(size: 12, design: .serif))
                .foregroundStyle(AntiqueTheme.mutedInk)

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "checkmark.circle")
                    .foregroundStyle(AntiqueTheme.forest)
                Text(checks.filter(\.1).map(\.0).joined(separator: " · ").isEmpty
                     ? "Inga uppgifter dokumenterade ännu"
                     : "Dokumenterat: " + checks.filter(\.1).map(\.0).joined(separator: " · "))
                    .foregroundStyle(AntiqueTheme.ink)
            }
            .font(.system(size: 11, design: .serif))
        }
        .padding(16)
        .background(AntiqueTheme.paper.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.30), lineWidth: 1))
    }

    private var imageGallery: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(item.allImageFileNames.enumerated()), id: \.offset) { index, filename in
                        Group {
                            if let image = collection.image(named: filename) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 286, height: 260)
                                    .background(AntiqueTheme.parchment)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            } else {
                                ZStack {
                                    AntiqueTheme.parchment
                                    Image(systemName: "photo")
                                        .font(.largeTitle)
                                        .foregroundStyle(AntiqueTheme.brass)
                                }
                                .frame(width: 286, height: 260)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }
                        .overlay(alignment: .topTrailing) {
                            if index > 0 {
                                Button {
                                    removePhoto(filename)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .padding(9)
                                        .background(AntiqueTheme.walnut.opacity(0.9), in: Circle())
                                }
                                .padding(9)
                                .accessibilityLabel("Ta bort bilden")
                            } else {
                                Text("Omslagsbild")
                                    .font(.system(size: 10, weight: .medium, design: .serif))
                                    .foregroundStyle(AntiqueTheme.parchment)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 6)
                                    .background(AntiqueTheme.forest.opacity(0.92))
                                    .padding(9)
                            }
                        }
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.32), lineWidth: 1))
                    }
                }
            }

            PhotosPicker(selection: $selectedImages, maxSelectionCount: 8, matching: .images) {
                Label("Lägg till fler bilder", systemImage: "plus")
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(AntiqueTheme.forest)
            }
        }
    }

    @ViewBuilder
    private var messageView: some View {
        if let message {
            Text(message)
                .font(.system(size: 13, design: .serif))
                .foregroundStyle(AntiqueTheme.forest)
        }
    }

    private var saveButton: some View {
        Button(action: save) {
            Label("Spara ändringar", systemImage: "checkmark")
                .font(.system(size: 16, weight: .medium, design: .serif))
                .foregroundStyle(AntiqueTheme.parchment)
                .frame(maxWidth: .infinity)
                .padding(15)
                .background(AntiqueTheme.forest)
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .disabled(!pricesAreValid)
        .padding(.top, 4)
        .padding(.bottom, 28)
    }

    private var valuationSection: some View {
        section("Värderingsunderlag") {
            Label("Egen uppskattning", systemImage: "scale.3d")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(AntiqueTheme.forest)
            Text("Inte en automatisk marknadsvärdering. Dokumentera alltid vad uppskattningen bygger på.")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(AntiqueTheme.mutedInk)
            editField("Lägre värde (kr)", text: $item.valuationLow)
                .keyboardType(.decimalPad)
            optionalPriceWarning(item.valuationLow, label: "Det lägre värdet")
            editField("Högre värde (kr)", text: $item.valuationHigh)
                .keyboardType(.decimalPad)
            optionalPriceWarning(item.valuationHigh, label: "Det högre värdet")
            if valuationRangeIsReversed {
                Text("Det högre värdet måste vara minst lika stort som det lägre.")
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(.red)
            }
            editArea("Kommentar till uppskattningen", text: $item.valuationNotes,
                     hint: "Vad bygger bedömningen på? Skick, jämförelseobjekt …")

            BrassDivider()
            evidenceOverview

            HStack {
                Text("Jämförelseobjekt och källor")
                    .font(AntiqueTheme.title(18))
                    .foregroundStyle(AntiqueTheme.forest)
                Spacer()
                Button {
                    showingEvidenceForm = true
                } label: {
                    Image(systemName: "plus.circle")
                        .font(.title3)
                        .foregroundStyle(AntiqueTheme.brass)
                }
            }

            if item.evidence.isEmpty {
                Text("Inga prisreferenser tillagda. Lägg bara in uppgifter du kan koppla till en källa.")
                    .font(.system(size: 12, design: .serif))
                    .foregroundStyle(AntiqueTheme.mutedInk)
            } else {
                ForEach(item.evidence) { evidence in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(evidence.kind.title.uppercased())
                                .font(.system(size: 9, weight: .semibold, design: .serif))
                                .tracking(1)
                                .foregroundStyle(AntiqueTheme.brass)
                            Spacer()
                            Text(evidence.amount + " kr")
                                .font(.system(size: 15, weight: .medium, design: .serif))
                                .foregroundStyle(AntiqueTheme.forest)
                        }
                        Text(evidence.sourceName)
                            .font(.system(size: 14, design: .serif))
                            .foregroundStyle(AntiqueTheme.ink)
                        Text(evidenceMeaning(evidence.kind))
                            .font(.system(size: 11, design: .serif))
                            .foregroundStyle(AntiqueTheme.mutedInk)
                        if let date = evidence.date {
                            Text(date.formatted(date: .long, time: .omitted))
                                .font(.system(size: 11, design: .serif))
                                .foregroundStyle(AntiqueTheme.mutedInk)
                        }
                        if !evidence.url.isEmpty {
                            if let url = URL(string: evidence.url), ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
                                Link(destination: url) {
                                    Label("Öppna källan", systemImage: "arrow.up.right.square")
                                        .font(.system(size: 11, design: .serif))
                                }
                                .tint(AntiqueTheme.forest)
                            } else {
                                Text(evidence.url)
                                    .font(.system(size: 11, design: .serif))
                                    .foregroundStyle(AntiqueTheme.mutedInk)
                                    .textSelection(.enabled)
                            }
                        }
                        if let condition = evidence.itemCondition, !condition.isEmpty {
                            evidenceDetail(label: "SKICK", value: condition)
                        }
                        if let model = evidence.modelDetails, !model.isEmpty {
                            evidenceDetail(label: "MODELL / UTFÖRANDE", value: model)
                        }
                        if let comparison = evidence.comparabilityNotes, !comparison.isEmpty {
                            evidenceDetail(label: "JÄMFÖRBARHET", value: comparison)
                        }
                        if !evidence.notes.isEmpty {
                            Text(evidence.notes)
                                .font(.system(size: 12, design: .serif))
                                .foregroundStyle(AntiqueTheme.mutedInk)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AntiqueTheme.parchment.opacity(0.52))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.24), lineWidth: 1))
                    .onTapGesture {
                        evidenceToEdit = evidence
                    }
                    .contextMenu {
                        Button {
                            evidenceToEdit = evidence
                        } label: {
                            Label("Redigera prisreferens", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            item.evidence.removeAll { $0.id == evidence.id }
                            save()
                        } label: {
                            Label("Ta bort prisreferens", systemImage: "trash")
                        }
                    }
                    BrassDivider()
                }
            }
        }
    }

    private func evidenceDetail(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .semibold, design: .serif))
                .tracking(0.7)
                .foregroundStyle(AntiqueTheme.brass)
            Text(value)
                .font(.system(size: 12, design: .serif))
                .foregroundStyle(AntiqueTheme.mutedInk)
        }
    }

    private var evidenceOverview: some View {
        let sold = item.evidence.filter { $0.kind == .realizedSale }.count
        let other = item.evidence.count - sold
        return HStack(spacing: 10) {
            evidenceCount(title: "Klubbat", count: sold, symbol: "hammer")
            evidenceCount(title: "Övriga prisuppgifter", count: other, symbol: "doc.text")
        }
    }

    private func evidenceCount(title: String, count: Int, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title.uppercased(), systemImage: symbol)
                .font(.system(size: 9, weight: .semibold, design: .serif))
                .tracking(0.6)
                .foregroundStyle(AntiqueTheme.walnut)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text("\(count)")
                .font(.system(size: 22, weight: .medium, design: .serif).monospacedDigit())
                .foregroundStyle(AntiqueTheme.forest)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(AntiqueTheme.parchment.opacity(0.68))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.26), lineWidth: 1))
    }

    private func evidenceMeaning(_ kind: SavedPriceEvidence.EvidenceKind) -> String {
        switch kind {
        case .realizedSale:
            return "Faktiskt försäljningspris – starkast som jämförelse när skick och utförande liknar föremålet."
        case .askingPrice:
            return "Begärt pris – visar säljarens prisnivå, inte vad en köpare har betalat."
        case .auctionEstimate:
            return "Auktionsvärdering – ett bedömt spann eller riktpris före försäljning."
        case .expertOpinion:
            return "Expertbedömning – värdera tillsammans med vem som gjort bedömningen och på vilka grunder."
        case .unknown:
            return "Prisuppgiftens typ är okänd. Kontrollera källan innan den används som jämförelse."
        }
    }

    private var pricesAreValid: Bool {
        let optionalValues = [item.purchasePrice, item.valuationLow, item.valuationHigh]
        guard optionalValues.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || AntiquePriceInput.normalized($0) != nil }) else {
            return false
        }
        return !valuationRangeIsReversed
    }

    private var valuationRangeIsReversed: Bool {
        guard let low = AntiquePriceInput.normalized(item.valuationLow),
              let high = AntiquePriceInput.normalized(item.valuationHigh),
              let lowValue = Decimal(string: low, locale: Locale(identifier: "en_US_POSIX")),
              let highValue = Decimal(string: high, locale: Locale(identifier: "en_US_POSIX")) else {
            return false
        }
        return highValue < lowValue
    }

    @ViewBuilder
    private func optionalPriceWarning(_ value: String, label: String) -> some View {
        if !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && AntiquePriceInput.normalized(value) == nil {
            Text("\(label) måste vara ett positivt belopp, exempelvis 1250 eller 1 250,50.")
                .font(.system(size: 11, design: .serif))
                .foregroundStyle(.red)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 9) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(AntiqueTheme.brass)
                    .frame(width: 3, height: 22)
                Text(title)
                    .font(AntiqueTheme.title(21))
                    .foregroundStyle(AntiqueTheme.forest)
            }
            content()
        }
        .padding(16)
        .background(AntiqueTheme.paper.opacity(0.88))
        .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.24), lineWidth: 1))
    }

    private func editField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundStyle(AntiqueTheme.walnut)
            TextField(title, text: text)
                .font(.system(size: 14, design: .serif))
                .padding(12)
                .background(AntiqueTheme.parchment.opacity(0.55), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.28), lineWidth: 1))
        }
    }

    private func editArea(_ title: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundStyle(AntiqueTheme.walnut)
            TextField(hint, text: text, axis: .vertical)
                .font(.system(size: 14, design: .serif))
                .lineLimit(3...6)
                .padding(12)
                .background(AntiqueTheme.parchment.opacity(0.62), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.28), lineWidth: 1))
        }
    }

    private func eyebrow(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold, design: .serif))
            .tracking(2)
            .foregroundStyle(AntiqueTheme.brass)
    }


    private func exportCatalogSheet() {
        do {
            let url = try AntiqueCatalogPDF.create(item: item, coverImage: collection.image(for: item))
            exportedPDF = url
        } catch {
            message = "PDF-filen kunde inte skapas: \\(error.localizedDescription)"
        }
    }

    private func removePhoto(_ filename: String) {
        do {
            try collection.removeAdditionalImage(filename, from: item.id)
            refreshImageReferencesFromCollection()
            message = "Bilden har tagits bort."
        } catch {
            message = error.localizedDescription
        }
    }

    private func save() {
        do {
            try collection.update(item)
            message = "Ändringarna är sparade."
        } catch {
            message = error.localizedDescription
        }
    }

    private func deleteItem() {
        do {
            try collection.delete(item)
            dismiss()
        } catch {
            message = error.localizedDescription
        }
    }
}

private struct AddEvidenceSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onAdd: (SavedPriceEvidence) -> Void

    @State private var sourceName: String
    @State private var amount: String
    @State private var kind: SavedPriceEvidence.EvidenceKind
    @State private var url: String
    @State private var notes: String
    @State private var itemCondition: String
    @State private var modelDetails: String
    @State private var comparabilityNotes: String
    @State private var evidenceDate: Date
    @State private var dateIsUnknown: Bool

    init(evidence: SavedPriceEvidence? = nil, onAdd: @escaping (SavedPriceEvidence) -> Void) {
        self.onAdd = onAdd
        _sourceName = State(initialValue: evidence?.sourceName ?? "")
        _amount = State(initialValue: evidence?.amount ?? "")
        _kind = State(initialValue: evidence?.kind ?? .realizedSale)
        _url = State(initialValue: evidence?.url ?? "")
        _notes = State(initialValue: evidence?.notes ?? "")
        _itemCondition = State(initialValue: evidence?.itemCondition ?? "")
        _modelDetails = State(initialValue: evidence?.modelDetails ?? "")
        _comparabilityNotes = State(initialValue: evidence?.comparabilityNotes ?? "")
        _evidenceDate = State(initialValue: evidence?.date ?? Date())
        _dateIsUnknown = State(initialValue: evidence?.date == nil)
        _editingID = State(initialValue: evidence?.id)
    }

    @State private var editingID: UUID?

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(editingID == nil ? "Lägg till prisreferens" : "Redigera prisreferens")
                            .font(AntiqueTheme.title(26))
                            .foregroundStyle(AntiqueTheme.forest)
                        field("Auktionshus / källa", text: $sourceName)
                        field("Pris i kronor", text: $amount)
                            .keyboardType(.decimalPad)
                        if !amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !hasValidAmount {
                            Text("Ange ett positivt belopp, exempelvis 1250 eller 1250,50.")
                                .font(.system(size: 11, design: .serif))
                                .foregroundStyle(.red)
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            Text("Typ av prisuppgift")
                                .font(.system(size: 12, weight: .medium, design: .serif))
                                .foregroundStyle(AntiqueTheme.walnut)
                            Picker("Typ", selection: $kind) {
                                ForEach(availableEvidenceKinds) { value in
                                    Text(value.title).tag(value)
                                }
                            }
                            .tint(AntiqueTheme.forest)
                        }

                        Toggle("Datum saknas", isOn: $dateIsUnknown)
                            .font(.system(size: 13, design: .serif))
                            .tint(AntiqueTheme.forest)
                        if !dateIsUnknown {
                            DatePicker("Datum för prisuppgiften", selection: $evidenceDate, displayedComponents: .date)
                                .font(.system(size: 13, design: .serif))
                                .tint(AntiqueTheme.forest)
                        }

                        field("Länk till källan (om finns)", text: $url)
                        if !url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !hasValidSourceURL {
                            Text("Ange en fullständig webbadress som börjar med https:// eller http://.")
                                .font(.system(size: 11, design: .serif))
                                .foregroundStyle(.red)
                        }
                        field("Skick på jämförelseobjektet", text: $itemCondition)
                        field("Modell, serie eller utförande", text: $modelDetails)
                        field("Hur väl går det att jämföra?", text: $comparabilityNotes)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Anteckning")
                                .font(.system(size: 12, weight: .medium, design: .serif))
                                .foregroundStyle(AntiqueTheme.walnut)
                            TextField("Övriga uppgifter om försäljningen …", text: $notes, axis: .vertical)
                                .font(.system(size: 14, design: .serif))
                                .lineLimit(2...4)
                                .padding(12)
                                .background(AntiqueTheme.parchment.opacity(0.65), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.28), lineWidth: 1))
                        }
                        Text("Ett begärt pris är inte samma sak som ett faktiskt försäljningspris. Välj rätt kategori.")
                            .font(.system(size: 12, design: .serif))
                            .foregroundStyle(AntiqueTheme.mutedInk)
                    }
                    .padding(22)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Avbryt") { dismiss() }.foregroundStyle(AntiqueTheme.forest)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(editingID == nil ? "Lägg till" : "Spara") {
                        onAdd(SavedPriceEvidence(id: editingID ?? UUID(),
                                                 sourceName: sourceName.trimmingCharacters(in: .whitespacesAndNewlines),
                                                 amount: normalizedAmount ?? amount.trimmingCharacters(in: .whitespacesAndNewlines),
                                                 kind: kind, date: dateIsUnknown ? nil : evidenceDate, url: url.trimmingCharacters(in: .whitespacesAndNewlines),
                                                 notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                                                 itemCondition: itemCondition.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : itemCondition.trimmingCharacters(in: .whitespacesAndNewlines),
                                                 modelDetails: modelDetails.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : modelDetails.trimmingCharacters(in: .whitespacesAndNewlines),
                                                 comparabilityNotes: comparabilityNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : comparabilityNotes.trimmingCharacters(in: .whitespacesAndNewlines)))
                        dismiss()
                    }
                    .disabled(sourceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !hasValidAmount || !hasValidSourceURL)
                    .foregroundStyle(AntiqueTheme.forest)
                }
            }
        }
    }

    private var normalizedAmount: String? {
        AntiquePriceInput.normalized(amount)
    }

    private var hasValidAmount: Bool {
        guard let normalizedAmount,
              let value = Decimal(string: normalizedAmount, locale: Locale(identifier: "en_US_POSIX")) else {
            return false
        }
        return value > 0
    }

    private var hasValidSourceURL: Bool {
        let value = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return true }
        guard let components = URLComponents(string: value),
              let scheme = components.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              let host = components.host,
              !host.isEmpty else {
            return false
        }
        return true
    }

    // Keep legacy/unknown values visible while editing. Otherwise SwiftUI's
    // Picker has no matching tag and may silently display a misleading selection.
    private var availableEvidenceKinds: [SavedPriceEvidence.EvidenceKind] {
        var values = SavedPriceEvidence.EvidenceKind.allCases
        if case .unknown = kind {
            values.insert(kind, at: 0)
        }
        return values
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundStyle(AntiqueTheme.walnut)
            TextField(title, text: text)
                .font(.system(size: 14, design: .serif))
                .padding(12)
                .background(AntiqueTheme.parchment.opacity(0.65), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(AntiqueTheme.brass.opacity(0.28), lineWidth: 1))
        }
    }
}


private struct ActivityShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

private enum AntiqueCatalogPDF {
    static func create(item: SavedAntique, coverImage: UIImage?) throws -> URL {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        let safeTitle = item.title
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: "\\", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let uniqueSuffix = UUID().uuidString.prefix(8)
        let filename = "Antikspanaren-\(safeTitle.isEmpty ? "Föremål" : safeTitle)-\(uniqueSuffix).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        let ink = UIColor(red: 0.12, green: 0.16, blue: 0.13, alpha: 1)
        let green = UIColor(red: 0.055, green: 0.145, blue: 0.105, alpha: 1)
        let brass = UIColor(red: 0.76, green: 0.59, blue: 0.30, alpha: 1)
        let paper = UIColor(red: 0.96, green: 0.93, blue: 0.86, alpha: 1)

        var sections: [(String, String)] = [
            ("TILLVERKARE / KONSTNÄR", item.maker),
            ("TIDSPERIOD", item.estimatedPeriod),
            ("MATERIAL", item.materials),
            ("MÄRKNINGAR OCH KÄNNETECKEN", item.markings),
            ("SKICK", item.conditionNotes),
            ("HISTORIK OCH PROVENIENS", item.provenance),
            ("INKÖPSPRIS", item.purchasePrice.isEmpty ? "" : item.purchasePrice + " kr"),
            ("EGEN VÄRDEUPPSKATTNING", [item.valuationLow, item.valuationHigh].filter { !$0.isEmpty }.joined(separator: " – ") + ((item.valuationLow.isEmpty && item.valuationHigh.isEmpty) ? "" : " kr")),
            ("KOMMENTAR TILL UPPSKATTNINGEN", item.valuationNotes),
            ("ANTECKNINGAR", item.notes)
        ]
        for evidence in item.evidence {
            let dateText: String
            if let evidenceDate = evidence.date {
                dateText = evidenceDate.formatted(date: .numeric, time: .omitted)
            } else {
                dateText = "Datum saknas"
            }

            var detailLines: [String] = [
                "Källa: \(evidence.sourceName)",
                "Prisuppgift: \(evidence.amount) kr",
                "Datum: \(dateText)"
            ]

            if let condition = evidence.itemCondition, !condition.isEmpty {
                detailLines.append("Skick: \(condition)")
            }
            if let modelDetails = evidence.modelDetails, !modelDetails.isEmpty {
                detailLines.append("Modell / utförande: \(modelDetails)")
            }
            if let comparabilityNotes = evidence.comparabilityNotes, !comparabilityNotes.isEmpty {
                detailLines.append("Jämförbarhet: \(comparabilityNotes)")
            }
            if !evidence.url.isEmpty {
                detailLines.append("Källänk: \(evidence.url)")
            }
            if !evidence.notes.isEmpty {
                detailLines.append("Övriga anteckningar: \(evidence.notes)")
            }

            let details = detailLines.joined(separator: "\n")
            sections.append((evidence.kind.title.uppercased(), details))
        }
        sections = sections.filter { !$0.1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        let labelAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont(name: "Georgia-Bold", size: 9) ?? UIFont.boldSystemFont(ofSize: 9),
            .foregroundColor: green,
            .kern: 0.7
        ]
        let bodyParagraph = NSMutableParagraphStyle()
        bodyParagraph.lineSpacing = 3
        let bodyAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont(name: "Georgia", size: 10) ?? UIFont.systemFont(ofSize: 10),
            .foregroundColor: ink,
            .paragraphStyle: bodyParagraph
        ]

        let data = renderer.pdfData { context in
            var pageNumber = 0
            var y: CGFloat = 70
            let bottomLimit: CGFloat = 720

            func beginPage(first: Bool) {
                context.beginPage()
                pageNumber += 1
                paper.setFill()
                context.cgContext.fill(page)
                brass.setStroke()
                context.cgContext.setLineWidth(1)
                context.cgContext.stroke(page.insetBy(dx: 28, dy: 28))

                let masthead = "ANTIKSPANAREN  ·  FÖREMÅLSKATALOG"
                (masthead as NSString).draw(at: CGPoint(x: 46, y: 44), withAttributes: [
                    .font: UIFont(name: "Georgia-Bold", size: 9) ?? UIFont.boldSystemFont(ofSize: 9),
                    .foregroundColor: brass,
                    .kern: 1.5
                ])

                if first {
                    var titleY: CGFloat = 70
                    if let coverImage {
                        let imageRect = CGRect(x: 46, y: titleY, width: 135, height: 125)
                        let ratio = min(imageRect.width / max(coverImage.size.width, 1), imageRect.height / max(coverImage.size.height, 1))
                        let size = CGSize(width: coverImage.size.width * ratio, height: coverImage.size.height * ratio)
                        coverImage.draw(in: CGRect(x: imageRect.midX - size.width / 2, y: imageRect.midY - size.height / 2, width: size.width, height: size.height))
                        titleY += 137
                    }
                    (item.title as NSString).draw(in: CGRect(x: 46, y: titleY, width: 520, height: 48), withAttributes: [
                        .font: UIFont(name: "Georgia", size: 24) ?? UIFont.systemFont(ofSize: 24),
                        .foregroundColor: green
                    ])
                    y = titleY + 58
                } else {
                    (item.title as NSString).draw(in: CGRect(x: 46, y: 68, width: 520, height: 25), withAttributes: [
                        .font: UIFont(name: "Georgia", size: 15) ?? UIFont.systemFont(ofSize: 15),
                        .foregroundColor: green
                    ])
                    y = 108
                }

                let footer = "Skapad \(Date.now.formatted(date: .long, time: .omitted))  ·  Sida \(pageNumber)"
                (footer as NSString).draw(at: CGPoint(x: 46, y: 755), withAttributes: [
                    .font: UIFont(name: "Georgia", size: 8) ?? UIFont.systemFont(ofSize: 8),
                    .foregroundColor: UIColor.darkGray
                ])
            }

            func beginContinuationPage(for heading: String) {
                beginPage(first: false)
                let continuation = heading + "  ·  FORTS."
                (continuation as NSString).draw(
                    in: CGRect(x: 46, y: y, width: 520, height: 14),
                    withAttributes: labelAttributes
                )
                y += 18
            }

            beginPage(first: true)

            for (heading, value) in sections {
                let labelSize = (heading as NSString).boundingRect(
                    with: CGSize(width: 520, height: CGFloat.greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: labelAttributes,
                    context: nil
                ).height
                let valueSize = (value as NSString).boundingRect(
                    with: CGSize(width: 520, height: CGFloat.greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: bodyAttributes,
                    context: nil
                ).height
                let sectionHeight = labelSize + 4 + valueSize + 13

                if y + min(sectionHeight, 90) > bottomLimit {
                    beginPage(first: false)
                }

                (heading as NSString).draw(in: CGRect(x: 46, y: y, width: 520, height: labelSize + 2), withAttributes: labelAttributes)
                y += labelSize + 4

                var remaining = value as NSString
                while remaining.length > 0 {
                    let availableHeight = bottomLimit - y
                    if availableHeight < 28 {
                        beginContinuationPage(for: heading)
                        continue
                    }

                    let fullSize = remaining.boundingRect(
                        with: CGSize(width: 520, height: CGFloat.greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: bodyAttributes,
                        context: nil
                    )
                    if fullSize.height <= availableHeight {
                        remaining.draw(in: CGRect(x: 46, y: y, width: 520, height: availableHeight), withAttributes: bodyAttributes)
                        y += fullSize.height + 13
                        remaining = ""
                    } else {
                        var low = 1
                        var high = remaining.length
                        var best = 0
                        while low <= high {
                            let mid = (low + high) / 2
                            let candidate = remaining.substring(to: mid) as NSString
                            let size = candidate.boundingRect(
                                with: CGSize(width: 520, height: CGFloat.greatestFiniteMagnitude),
                                options: [.usesLineFragmentOrigin, .usesFontLeading],
                                attributes: bodyAttributes,
                                context: nil
                            )
                            if size.height <= availableHeight - 8 {
                                best = mid
                                low = mid + 1
                            } else {
                                high = mid - 1
                            }
                        }
                        if best == 0 {
                            beginContinuationPage(for: heading)
                            continue
                        }
                        if best < remaining.length {
                            let split = (remaining.substring(to: best) as NSString).rangeOfCharacter(from: .whitespacesAndNewlines, options: .backwards)
                            if split.location != NSNotFound && split.location > best / 2 {
                                best = split.location + split.length
                            }
                        }
                        let chunk = remaining.substring(to: best) as NSString
                        let chunkSize = chunk.boundingRect(
                            with: CGSize(width: 520, height: CGFloat.greatestFiniteMagnitude),
                            options: [.usesLineFragmentOrigin, .usesFontLeading],
                            attributes: bodyAttributes,
                            context: nil
                        )
                        chunk.draw(in: CGRect(x: 46, y: y, width: 520, height: availableHeight), withAttributes: bodyAttributes)
                        y += chunkSize.height + 5
                        remaining = remaining.substring(from: best) as NSString
                        beginContinuationPage(for: heading)
                    }
                }
            }
        }

        try data.write(to: url, options: Data.WritingOptions.atomic)
        return url
    }
}

enum AntiquePriceInput {
    /// Normalize Swedish currency input while validating the grouping as entered.
    /// Returns a decimal-point representation suitable for storage.
    static func normalized(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let spaced = trimmed
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .replacingOccurrences(of: "\u{202f}", with: " ")

        let plainPattern = #"^[0-9]+(?:,[0-9]{1,2})?$"#
        let dotGroupedPattern = #"^[0-9]{1,3}(?:\.[0-9]{3})+(?:,[0-9]{1,2})?$"#
        let spaceGroupedPattern = #"^[0-9]{1,3}(?: [0-9]{3})+(?:,[0-9]{1,2})?$"#
        let isValid = spaced.range(of: plainPattern, options: .regularExpression) != nil
            || spaced.range(of: dotGroupedPattern, options: .regularExpression) != nil
            || spaced.range(of: spaceGroupedPattern, options: .regularExpression) != nil
        guard isValid else { return nil }

        let compact = spaced.replacingOccurrences(of: " ", with: "")
        guard let decimal = Decimal(
            string: compact.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: "."),
            locale: Locale(identifier: "en_US_POSIX")
        ), decimal > 0 else { return nil }

        return NSDecimalNumber(decimal: decimal).stringValue
    }
}
