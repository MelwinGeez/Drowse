//  NotesView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct NotesView: View {
    let video: SleepVideo

    @Environment(\.dismiss) private var dismiss
    @State private var notes: [VideoComment] = []
    @State private var newNote = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                videoHeader

                Divider()
                    .overlay(CozyTheme.border)

                noteEditor

                if notes.isEmpty {
                    emptyState
                } else {
                    notesList
                }
            }
            .background(CozyTheme.background)
            .navigationTitle("My Notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(CozyTheme.warmAccent)
                }
            }
            .onAppear {
                notes = VideoNotesPersistence.load(
                    for: video.youtubeID
                )
            }
        }
        .preferredColorScheme(.dark)
    }

    private var videoHeader: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(video.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CozyTheme.textPrimary)
                .lineLimit(2)

            Text(video.channel)
                .font(.caption)
                .foregroundStyle(CozyTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }

    private var noteEditor: some View {
        VStack(alignment: .trailing, spacing: 10) {
            TextField(
                "Write something to remember...",
                text: $newNote,
                axis: .vertical
            )
            .lineLimit(3...6)
            .padding(12)
            .background(CozyTheme.elevatedSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(CozyTheme.textPrimary)

            Button {
                addNote()
            } label: {
                Label("Save note", systemImage: "square.and.arrow.down")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CozyTheme.background)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 10)
                    .background(CozyTheme.warmAccent)
                    .clipShape(Capsule())
            }
            .disabled(newNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(
                newNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? 0.5 : 1
            )
        }
        .padding(16)
    }

    private var notesList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(notes) { note in
                    VStack(alignment: .leading, spacing: 9) {
                        HStack {
                            Text(note.author)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CozyTheme.warmAccent)

                            Spacer()

                            Text(note.timeAgo)
                                .font(.caption2)
                                .foregroundStyle(CozyTheme.textSecondary)

                            Menu {
                                Button(
                                    "Delete note",
                                    role: .destructive
                                ) {
                                    deleteNote(note)
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .foregroundStyle(CozyTheme.textSecondary)
                            }
                        }

                        Text(note.text)
                            .font(.subheadline)
                            .foregroundStyle(CozyTheme.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(14)
                    .background(CozyTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                }
            }
            .padding(16)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "note.text")
                .font(.system(size: 35))
                .foregroundStyle(CozyTheme.warmAccent)

            Text("No notes yet")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            Text("Keep track of timestamps, thoughts or things you want to remember.")
                .font(.subheadline)
                .foregroundStyle(CozyTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(25)
    }

    // MARK: - Actions

    private func addNote() {
        let cleanedText = newNote.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanedText.isEmpty else {
            return
        }

        let note = VideoComment(
            author: "You",
            timeAgo: Date.now.formatted(
                date: .abbreviated,
                time: .shortened
            ),
            text: cleanedText
        )

        notes.insert(note, at: 0)

        VideoNotesPersistence.save(
            notes,
            for: video.youtubeID
        )

        newNote = ""
    }

    private func deleteNote(_ note: VideoComment) {
        notes.removeAll {
            $0.id == note.id
        }

        VideoNotesPersistence.save(
            notes,
            for: video.youtubeID
        )
    }
}
