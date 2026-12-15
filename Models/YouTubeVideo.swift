//  YoutubeVideo.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.

import Foundation

// MARK: - Search response

struct YouTubeSearchResponse: Decodable {
    let nextPageToken: String?
    let items: [YouTubeSearchItem]
}

struct YouTubeSearchItem: Decodable {
    let id: YouTubeVideoID
    let snippet: YouTubeSnippet
}

struct YouTubeVideoID: Decodable {
    let videoId: String?
    let channelId: String?
}

struct YouTubeSnippet: Decodable {
    let title: String
    let description: String?
    let channelTitle: String
    let channelId: String?
    let publishedAt: String?
    let thumbnails: YouTubeThumbnails

    enum CodingKeys: String, CodingKey {
        case title
        case description
        case channelTitle
        case channelId
        case publishedAt
        case thumbnails
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        title = try container.decode(String.self, forKey: .title)
            .decodingHTMLEntities

        description = try container.decodeIfPresent(
            String.self,
            forKey: .description
        )?.decodingHTMLEntities

        // Video results use channelTitle.
        // Channel-search results use title for the channel name.
        channelTitle = try container.decodeIfPresent(
            String.self,
            forKey: .channelTitle
        )?.decodingHTMLEntities ?? title

        channelId = try container.decodeIfPresent(
            String.self,
            forKey: .channelId
        )

        publishedAt = try container.decodeIfPresent(
            String.self,
            forKey: .publishedAt
        )

        thumbnails = try container.decode(
            YouTubeThumbnails.self,
            forKey: .thumbnails
        )
    }
}

// MARK: - HTML entity decoding

    extension String {
        var decodingHTMLEntities: String {
        var result = self

        let namedEntities: [(String, String)] = [
            ("&amp;", "&"),
            ("&quot;", "\""),
            ("&apos;", "'"),
            ("&#39;", "'"),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&nbsp;", " ")
        ]

        // Decode twice to handle accidentally double-encoded text.
        for _ in 0..<5 {
            for (entity, replacement) in namedEntities {
                result = result.replacingOccurrences(
                    of: entity,
                    with: replacement
                )
            }

            let pattern = #"&#(?:x([0-9A-Fa-f]+)|([0-9]+));"#

            guard let regex = try? NSRegularExpression(
                pattern: pattern
            ) else {
                continue
            }

            let matches = regex.matches(
                in: result,
                range: NSRange(
                    result.startIndex..<result.endIndex,
                    in: result
                )
            )

            for match in matches.reversed() {
                let hexRange = Range(
                    match.range(at: 1),
                    in: result
                )

                let decimalRange = Range(
                    match.range(at: 2),
                    in: result
                )

                let value: UInt32?

                if let hexRange {
                    value = UInt32(
                        result[hexRange],
                        radix: 16
                    )
                } else if let decimalRange {
                    value = UInt32(result[decimalRange])
                } else {
                    value = nil
                }

                guard
                    let value,
                    let scalar = UnicodeScalar(value),
                    let replacementRange = Range(
                        match.range,
                        in: result
                    )
                else {
                    continue
                }

                result.replaceSubrange(
                    replacementRange,
                    with: String(scalar)
                )
            }
        }

        return result
    }
}

// MARK: - Thumbnails

struct YouTubeThumbnails: Decodable {
    let medium: YouTubeThumbnail?
    let high: YouTubeThumbnail?
    let defaultThumbnail: YouTubeThumbnail?

    enum CodingKeys: String, CodingKey {
        case medium
        case high
        case defaultThumbnail = "default"
    }
}

struct YouTubeThumbnail: Decodable {
    let url: String
}

// MARK: - Video details

struct YouTubeVideoDetailsResponse: Decodable {
    let items: [YouTubeVideoDetail]
}

struct YouTubeVideoDetail: Decodable {
    let id: String
    let contentDetails: YouTubeContentDetails
    let snippet: YouTubeVideoDetailSnippet
}

struct YouTubeContentDetails: Decodable {
    let duration: String
}

struct YouTubeVideoDetailSnippet: Decodable {
    let description: String?
    let channelId: String?
    let channelTitle: String?
    let publishedAt: String?
}

// MARK: - Channel details

struct YouTubeChannelResponse: Decodable {
    let items: [YouTubeChannel]
}

struct YouTubeChannel: Decodable {
    let id: String
    let snippet: YouTubeChannelSnippet
}

struct YouTubeChannelSnippet: Decodable {
    let thumbnails: YouTubeThumbnails
}

// MARK: - Combined metadata

struct YouTubeVideoMetadata {
    let description: String?
    let durationSeconds: Int?
    let publishedAt: Date?
    let channelID: String?
    let channelTitle: String?
    let channelThumbnailURL: URL?
}

// MARK: - Lightweight video model

struct YouTubeVideo: Identifiable {
    let id: String
    let title: String
    let creator: String
    let thumbnailURL: URL

    init?(from item: YouTubeSearchItem) {
        guard
            let videoID = item.id.videoId,
            let thumbnail =
                item.snippet.thumbnails.high
                ?? item.snippet.thumbnails.medium
                ?? item.snippet.thumbnails.defaultThumbnail,
            let url = URL(string: thumbnail.url)
        else {
            return nil
        }

        id = videoID
        title = item.snippet.title
        creator = item.snippet.channelTitle
        thumbnailURL = url
    }
}

// MARK: - Resolved channel

struct YouTubeResolvedChannel {
    let id: String
    let title: String
    let uploadsPlaylistID: String
}

struct YouTubeChannelDetailsResponse: Decodable {
    let items: [YouTubeChannelDetails]
}

struct YouTubeChannelDetails: Decodable {
    let id: String
    let snippet: YouTubeChannelDetailsSnippet
    let contentDetails: YouTubeChannelContentDetails
    let statistics: YouTubeChannelStatistics?
}

struct YouTubeChannelDetailsSnippet: Decodable {
    let title: String
}

struct YouTubeChannelContentDetails: Decodable {
    let relatedPlaylists: YouTubeRelatedPlaylists
}

struct YouTubeRelatedPlaylists: Decodable {
    let uploads: String
}

struct YouTubeChannelStatistics: Decodable {
    let subscriberCount: String?
}

// MARK: - Channel uploads playlist

struct YouTubePlaylistItemsResponse: Decodable {
    let nextPageToken: String?
    let items: [YouTubePlaylistItem]
}

struct YouTubePlaylistItem: Decodable {
    let snippet: YouTubePlaylistItemSnippet
    let contentDetails: YouTubePlaylistItemContentDetails?
}

struct YouTubePlaylistItemSnippet: Decodable {
    let title: String
    let description: String?
    let publishedAt: String?
    let thumbnails: YouTubeThumbnails?
    let resourceId: YouTubePlaylistResourceID?
}

struct YouTubePlaylistResourceID: Decodable {
    let videoId: String?
}

struct YouTubePlaylistItemContentDetails: Decodable {
    let videoId: String?
    let videoPublishedAt: String?
}
