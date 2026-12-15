//  YoutubeService.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.

import Foundation

enum YouTubeServiceError: Error, LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Missing YOUTUBE_API_KEY in the app configuration."

        case .invalidURL:
            return "The YouTube request URL was invalid."

        case .invalidResponse:
            return "YouTube returned an unexpected response."

        case .apiError(let message):
            return message
        }
    }
}

final class YouTubeService {
    private let baseURL =
        "https://www.googleapis.com/youtube/v3"

    private var apiKey: String {
        Bundle.main.object(
            forInfoDictionaryKey: "YOUTUBE_API_KEY"
        ) as? String ?? ""
    }

    // MARK: - Search

    func searchVideos(
        query: String,
        pageToken: String? = nil,
        maxResults: Int = 50,
        filters: SearchFilters = SearchFilters(),
        channelID: String? = nil
    ) async throws -> YouTubeSearchResponse {

        var parameters = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "type", value: "video"),
            URLQueryItem(name: "q", value: query),
            URLQueryItem(
                name: "maxResults",
                value: String(min(max(maxResults, 1), 50))
            ),
            URLQueryItem(name: "videoEmbeddable", value: "true"),
            URLQueryItem(name: "regionCode", value: "SE"),
            URLQueryItem(name: "relevanceLanguage", value: "en"),
            URLQueryItem(name: "safeSearch", value: "strict"),
            URLQueryItem(name: "order", value: filters.sort.apiValue)
        ]

        if let channelID {
            parameters.append(
                URLQueryItem(name: "channelId", value: channelID)
            )
        }

        if let duration = filters.duration.apiValue {
            parameters.append(
                URLQueryItem(name: "videoDuration", value: duration)
            )
        }

        if let publishedAfter = filters.uploadDate.publishedAfter {
            let formatter = ISO8601DateFormatter()
            parameters.append(
                URLQueryItem(
                    name: "publishedAfter",
                    value: formatter.string(from: publishedAfter)
                )
            )
        }

        if let pageToken {
            parameters.append(
                URLQueryItem(name: "pageToken", value: pageToken)
            )
        }

        return try await performRequest(
            endpoint: "search",
            parameters: parameters,
            responseType: YouTubeSearchResponse.self
        )
    }

    func searchChannels(
        query: String,
        pageToken: String? = nil,
        maxResults: Int = 25
    ) async throws -> YouTubeSearchResponse {

        var parameters = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "type", value: "channel"),
            URLQueryItem(name: "q", value: query),
            URLQueryItem(
                name: "maxResults",
                value: String(min(max(maxResults, 1), 50))
            ),
            URLQueryItem(name: "regionCode", value: "SE"),
            URLQueryItem(name: "relevanceLanguage", value: "en"),
            URLQueryItem(name: "safeSearch", value: "strict")
        ]

        if let pageToken {
            parameters.append(
                URLQueryItem(name: "pageToken", value: pageToken)
            )
        }

        return try await performRequest(
            endpoint: "search",
            parameters: parameters,
            responseType: YouTubeSearchResponse.self
        )
    }
    
    // MARK: - Channel uploads

    func resolveExactChannel(
        query: String
    ) async throws -> YouTubeResolvedChannel? {

        func normalized(_ value: String) -> String {
            value
                .folding(
                    options: [.caseInsensitive, .diacriticInsensitive],
                    locale: .current
                )
                .filter { $0.isLetter || $0.isNumber }
        }

        let normalizedQuery = normalized(query)

        guard !normalizedQuery.isEmpty else {
            return nil
        }

        let searchResponse = try await searchChannels(
            query: query,
            maxResults: 25
        )

        let candidates = searchResponse.items.filter {
            normalized($0.snippet.channelTitle) == normalizedQuery
        }

        let candidateIDs = candidates.compactMap {
            $0.id.channelId
        }

        guard !candidateIDs.isEmpty else {
            return nil
        }

        // Retrieve authoritative details for all exact-name matches.
        let details: YouTubeChannelDetailsResponse =
            try await performRequest(
                endpoint: "channels",
                parameters: [
                    URLQueryItem(
                        name: "part",
                        value: "snippet,contentDetails,statistics"
                    ),
                    URLQueryItem(
                        name: "id",
                        value: candidateIDs.joined(separator: ",")
                    )
                ],
                responseType: YouTubeChannelDetailsResponse.self
            )

        let exactMatches = details.items.filter {
            normalized($0.snippet.title) == normalizedQuery
        }

        guard !exactMatches.isEmpty else {
            return nil
        }

        // If multiple channels have the same displayed name,
        // prefer the one with the largest public subscriber count.
        let selectedChannel = exactMatches.max {
            let firstCount = UInt64(
                $0.statistics?.subscriberCount ?? ""
            ) ?? 0

            let secondCount = UInt64(
                $1.statistics?.subscriberCount ?? ""
            ) ?? 0

            return firstCount < secondCount
        }

        guard let channel = selectedChannel else {
            return nil
        }

        return YouTubeResolvedChannel(
            id: channel.id,
            title: channel.snippet.title,
            uploadsPlaylistID:
                channel.contentDetails.relatedPlaylists.uploads
        )
    }

        return nil
    }

    func fetchChannelUploads(
        playlistID: String,
        pageToken: String? = nil,
        maxResults: Int = 50
    ) async throws -> YouTubePlaylistItemsResponse {

        var parameters = [
            URLQueryItem(name: "part", value: "snippet,contentDetails"),
            URLQueryItem(
                name: "playlistId",
                value: playlistID
            ),
            URLQueryItem(
                name: "maxResults",
                value: String(min(max(maxResults, 1), 50))
            )
        ]

        if let pageToken {
            parameters.append(
                URLQueryItem(
                    name: "pageToken",
                    value: pageToken
                )
            )
        }

        return try await performRequest(
            endpoint: "playlistItems",
            parameters: parameters,
            responseType: YouTubePlaylistItemsResponse.self
        )
    }

    // MARK: - Video and channel metadata

    func fetchMetadata(
        videoIDs: [String]
    ) async throws -> [String: YouTubeVideoMetadata] {

        let uniqueVideoIDs = Array(Set(videoIDs))

        guard !uniqueVideoIDs.isEmpty else {
            return [:]
        }

        let videoResponse: YouTubeVideoDetailsResponse =
            try await performRequest(
                endpoint: "videos",
                parameters: [
                    URLQueryItem(
                        name: "part",
                        value: "contentDetails,snippet"
                    ),
                    URLQueryItem(
                        name: "id",
                        value: uniqueVideoIDs.joined(separator: ",")
                    )
                ],
                responseType: YouTubeVideoDetailsResponse.self
            )

        let channelIDs = Array(
            Set(
                videoResponse.items.compactMap {
                    $0.snippet.channelId
                }
            )
        )

        var channelThumbnails: [String: URL] = [:]

        // A channel-thumbnail failure should not discard video durations.
        if !channelIDs.isEmpty {
            do {
                channelThumbnails = try await fetchChannelThumbnails(
                    channelIDs: channelIDs
                )
            } catch {
                print("Could not load channel thumbnails: \(error)")
            }
        }

        var result: [String: YouTubeVideoMetadata] = [:]

        for item in videoResponse.items {
            let channelID = item.snippet.channelId

            result[item.id] = YouTubeVideoMetadata(
                description: item.snippet.description,
                durationSeconds: Self.durationInSeconds(
                    item.contentDetails.duration
                ),
                publishedAt: Self.parseDate(
                    item.snippet.publishedAt
                ),
                channelID: channelID,
                channelTitle: item.snippet.channelTitle,
                channelThumbnailURL: channelID.flatMap {
                    channelThumbnails[$0]
                }
            )
        }

        return result
    }

    private func fetchChannelThumbnails(
        channelIDs: [String]
    ) async throws -> [String: URL] {

        let response: YouTubeChannelResponse =
            try await performRequest(
                endpoint: "channels",
                parameters: [
                    URLQueryItem(name: "part", value: "snippet"),
                    URLQueryItem(
                        name: "id",
                        value: channelIDs.joined(separator: ",")
                    )
                ],
                responseType: YouTubeChannelResponse.self
            )

        var thumbnails: [String: URL] = [:]

        for channel in response.items {
            let thumbnail =
                channel.snippet.thumbnails.high
                ?? channel.snippet.thumbnails.medium
                ?? channel.snippet.thumbnails.defaultThumbnail

            if let thumbnail,
               let url = URL(string: thumbnail.url) {
                thumbnails[channel.id] = url
            }
        }

        return thumbnails
    }

    // MARK: - Request handling

    private func performRequest<T: Decodable>(
        endpoint: String,
        parameters: [URLQueryItem],
        responseType: T.Type
    ) async throws -> T {

        let cleanedAPIKey = apiKey.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanedAPIKey.isEmpty else {
            throw YouTubeServiceError.missingAPIKey
        }

        guard var components = URLComponents(
            string: "\(baseURL)/\(endpoint)"
        ) else {
            throw YouTubeServiceError.invalidURL
        }

        components.queryItems = parameters

        guard let url = components.url else {
            throw YouTubeServiceError.invalidURL
        }

        var request = URLRequest(url: url)

        request.setValue(
            cleanedAPIKey,
            forHTTPHeaderField: "X-Goog-Api-Key"
        )

        if let bundleID = Bundle.main.bundleIdentifier {
            request.setValue(
                bundleID,
                forHTTPHeaderField: "X-Ios-Bundle-Identifier"
            )
        }

        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        guard let httpResponse = response as? HTTPURLResponse else {
            throw YouTubeServiceError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let message = String(
                data: data,
                encoding: .utf8
            ) ?? "Unknown YouTube API error."

            throw YouTubeServiceError.apiError(message)
        }

        return try JSONDecoder().decode(
            responseType,
            from: data
        )
    }

    // MARK: - Formatting helpers

    private static func durationInSeconds(
        _ duration: String
    ) -> Int? {

        let pattern = #"PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?"#

        guard let regex = try? NSRegularExpression(
            pattern: pattern
        ) else {
            return nil
        }

        let range = NSRange(
            duration.startIndex..<duration.endIndex,
            in: duration
        )

        guard let match = regex.firstMatch(
            in: duration,
            range: range
        ) else {
            return nil
        }

        func component(_ index: Int) -> Int {
            guard
                let range = Range(match.range(at: index), in: duration)
            else {
                return 0
            }

            return Int(duration[range]) ?? 0
        }

        let hours = component(1)
        let minutes = component(2)
        let seconds = component(3)

        return hours * 3600 + minutes * 60 + seconds
    }

    private static func parseDate(_ value: String?) -> Date? {
        guard let value else {
            return nil
        }

        let formatter = ISO8601DateFormatter()

        if let date = formatter.date(from: value) {
            return date
        }

        formatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        return formatter.date(from: value)
    }
}
