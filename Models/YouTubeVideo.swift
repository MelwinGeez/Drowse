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
}

struct YouTubeSnippet: Decodable {
    let title: String
    let description: String?
    let channelTitle: String
    let channelId: String?
    let publishedAt: String?
    let thumbnails: YouTubeThumbnails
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
