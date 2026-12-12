//  YouTubeSuggestionService.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-12.

import Foundation

final class YouTubeSuggestionService {

    func fetchSuggestions(for query: String) async throws -> [String] {
        guard var components = URLComponents(
            string: "https://suggestqueries.google.com/complete/search"
        ) else {
            return []
        }

        components.queryItems = [
            URLQueryItem(name: "client", value: "firefox"),
            URLQueryItem(name: "ds", value: "yt"),
            URLQueryItem(name: "q", value: query)
        ]

        guard let url = components.url else {
            return []
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        guard
            let httpResponse = response as? HTTPURLResponse,
            httpResponse.statusCode == 200
        else {
            return []
        }

        guard
            let decoded = try JSONSerialization.jsonObject(
                with: data
            ) as? [Any],
            decoded.count > 1,
            let suggestions = decoded[1] as? [String]
        else {
            return []
        }

        return Array(
            suggestions
                .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                .uniqued()
                .prefix(6)
        )
    }
}

private extension Sequence where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
