//  CustomCategoriesView.swift
//  Drowse

//  Created by Melwin Gustafsson on 2026-12-08.

import SwiftUI

struct CustomCategoriesView: View {
    @ObservedObject var store: DrowseStore

    @Environment(\.dismiss) private var dismiss

    @State private var showingEditor = false
    @State private var editingCategory: DrowseCustomCategory?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    if store.customCategories.isEmpty {
                        ContentUnavailableView(
                            "No custom categories",
                            systemImage: "square.grid.2x2",
                            description: Text(
                                "Create categories using the search terms and topics you enjoy."
                            )
                        )
                    } else {
                        ForEach(store.customCategories) { category in
                            categoryRow(category)
                        }
                    }
                }
                .padding(18)
            }
            .background(CozyTheme.background)
            .navigationTitle("My categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(CozyTheme.warmAccent)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editingCategory = nil
                        showingEditor = true
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(CozyTheme.warmAccent)
                    }
                    .accessibilityLabel("Create category")
                }
            }
            .sheet(isPresented: $showingEditor) {
                CustomCategoryEditorSheet(
                    category: editingCategory
                ) { category in
                    store.saveCustomCategory(category)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func categoryRow(
        _ category: DrowseCustomCategory
    ) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(category.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)

                Spacer()

                Menu {
                    Button {
                        editingCategory = category
                        showingEditor = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        store.deleteCustomCategory(category)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(CozyTheme.textSecondary)
                        .padding(8)
                }
            }

            Text(category.searchTerms.joined(separator: " · "))
                .font(.caption)
                .foregroundStyle(CozyTheme.textSecondary)
                .lineLimit(3)
        }
        .padding(15)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

private struct CustomCategoryEditorSheet: View {
    let category: DrowseCustomCategory?
    let onSave: (DrowseCustomCategory) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var searchTermsText: String

    init(
        category: DrowseCustomCategory?,
        onSave: @escaping (DrowseCustomCategory) -> Void
    ) {
        self.category = category
        self.onSave = onSave

        _name = State(initialValue: category?.name ?? "")
        _searchTermsText = State(
            initialValue: category?.searchTerms.joined(separator: ", ") ?? ""
        )
    }

    private var parsedTerms: [String] {
        searchTermsText
            .components(
                separatedBy: CharacterSet(charactersIn: ",\n")
            )
            .map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            .filter { !$0.isEmpty }
    }

    private var canSave: Bool {
        !name.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty && !parsedTerms.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Category name") {
                    TextField(
                        "e.g. Cozy Terraria",
                        text: $name
                    )
                }

                Section("YouTube search terms") {
                    TextField(
                        "e.g. Terraria, cozy gaming, no commentary",
                        text: $searchTermsText,
                        axis: .vertical
                    )
                    .lineLimit(3...6)

                    Text(
                        "Separate search phrases with commas or new lines. Drowse combines them when finding videos."
                    )
                    .font(.caption)
                    .foregroundStyle(CozyTheme.textSecondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CozyTheme.background)
            .navigationTitle(
                category == nil ? "New category" : "Edit category"
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(CozyTheme.textSecondary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        saveCategory()
                    }
                    .disabled(!canSave)
                    .foregroundStyle(CozyTheme.warmAccent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func saveCategory() {
        let cleanedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanedName.isEmpty, !parsedTerms.isEmpty else {
            return
        }

        var updatedCategory = category ?? DrowseCustomCategory(
            name: cleanedName,
            searchTerms: parsedTerms
        )

        updatedCategory.name = cleanedName
        updatedCategory.searchTerms = parsedTerms

        onSave(updatedCategory)
        dismiss()
    }
}
