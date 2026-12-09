//  NotesView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct NotesView: View {
    let video: SleepVideo

    @FocusState private var isNoteFieldFocused: Bool
    @State private var comments: [VideoComment] = []
    @State private var newComment = ""

    private var canPost: Bool {
        !newComment.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            Text("Notes")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            commentEditor

            if comments.isEmpty {
                emptyState
            } else {
                commentsList
            }
        }
        .padding(15)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 15))
        .padding(.horizontal, 18)
        .onAppear {
            comments = VideoNotesPersistence.load(
                for: video.youtubeID
            )
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()

                Button("Done") {
                    isNoteFieldFocused = false
                }
                .foregroundStyle(CozyTheme.warmAccent)
            }
        }
    }

    private var commentEditor: some View {
        VStack(alignment: .trailing, spacing: 10) {
            TextField(
                "Write a note...",
                text: $newComment,
                axis: .vertical
            )
            .lineLimit(2...5)
            .padding(12)
            .focused($isNoteFieldFocused)
            .background(CozyTheme.elevatedSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(CozyTheme.textPrimary)

            Button {
                addComment()
            } label: {
                Label("Save note", systemImage: "paperplane.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CozyTheme.background)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 10)
                    .background(CozyTheme.warmAccent)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canPost)
            .opacity(canPost ? 1 : 0.5)
        }
    }

    private var commentsList: some View {
        VStack(spacing: 13) {
            ForEach(comments) { comment in
                VStack(alignment: .leading, spacing: 9) {
                    HStack {
                        Text(comment.author)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CozyTheme.warmAccent)

                        Spacer()

                        Text(comment.timeAgo)
                            .font(.caption2)
                            .foregroundStyle(CozyTheme.textSecondary)

                        Menu {
                            Button(
                                "Delete note",
                                role: .destructive
                            ) {
                                deleteComment(comment)
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .foregroundStyle(CozyTheme.textSecondary)
                        }
                    }

                    Text(comment.text)
                        .font(.subheadline)
                        .foregroundStyle(CozyTheme.textPrimary)
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                }
                .padding(12)
                .background(CozyTheme.elevatedSurface.opacity(0.65))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 7) {
            Text("No notes yet")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(CozyTheme.textPrimary)

            Text("Leave your first note here.")
                .font(.caption)
                .foregroundStyle(CozyTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
    }

    // MARK: - Actions

    private func addComment() {
        let cleanedText = newComment.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanedText.isEmpty else {
            return
        }

        let comment = VideoComment(
            author: "You",
            timeAgo: Date.now.formatted(
                date: .abbreviated,
                time: .shortened
            ),
            text: cleanedText
        )

        comments.insert(comment, at: 0)

        VideoNotesPersistence.save(
            comments,
            for: video.youtubeID
        )

        newComment = ""
    }

    private func deleteComment(_ comment: VideoComment) {
        comments.removeAll {
            $0.id == comment.id
        }

        VideoNotesPersistence.save(
            comments,
            for: video.youtubeID
        )
    }
}
