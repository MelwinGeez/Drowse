//  SearchResultsView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-12.

import SwiftUI

struct SearchResultsView: View {
    @ObservedObject var store: DrowseStore

    let query: String
    let results: [SleepVideo]
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 14) {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Search results")
                        .font(.headline)
                        .foregroundStyle(CozyTheme.textPrimary)

                    Text(query)
                        .font(.caption)
                        .foregroundStyle(CozyTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Text("\(results.count)")
                    .font(.caption)
                    .foregroundStyle(CozyTheme.textSecondary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)

            Divider()
                .overlay(CozyTheme.border)

            if results.isEmpty {
                Spacer()

                VStack(spacing: 12) {
                    Image(systemName: "moon.zzz")
                        .font(.system(size: 38))
                        .foregroundStyle(CozyTheme.warmAccent)

                    Text("No results found")
                        .font(.headline)
                        .foregroundStyle(CozyTheme.textPrimary)

                    Text("Try searching for something else.")
                        .font(.subheadline)
                        .foregroundStyle(CozyTheme.textSecondary)
                }

                Spacer()
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        ForEach(results) { video in
                            Button {
                                store.openVideo(video)
                            } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(video.title)
                                        .font(.system(
                                            size: 15,
                                            weight: .medium
                                        ))
                                        .foregroundStyle(CozyTheme.textPrimary)
                                        .multilineTextAlignment(.leading)

                                    Text(video.channel)
                                        .font(.caption)
                                        .foregroundStyle(CozyTheme.textSecondary)
                                }
                                .frame(
                                    maxWidth: .infinity,
                                    alignment: .leading
                                )
                                .padding(14)
                                .background(CozyTheme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CozyTheme.background)
    }
}

