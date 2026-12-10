//  SleepModels.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import Foundation

enum SleepCategory: String, CaseIterable, Identifiable, Codable, Hashable {
    case forYou = "For you"
    case gaming = "Gaming"
    case spooky = "Spooky"
    case rain = "Rain"
    case ocean = "Ocean"
    case fireplace = "Fireplace"
    case nature = "Nature"
    case whiteNoise = "White Noise"
    case asmr = "ASMR"
    case sleepMusic = "Sleep music"
    case lofi = "Lo-fi"
    case stories = "Stories"
    case cozyRooms = "Cozy rooms"

    var id: String { rawValue }

    var searchQueries: [String] {
        switch self {
        case .forYou:
            return [
                "cozy sleep ambience no talking",
                "relaxing rain fireplace ambience",
                "peaceful gaming ambience longplay",
                "calming nature sounds for sleep",
                "cozy bedroom ambience nighttime"
            ]

        case .gaming:
            return [
                "cozy gaming let's play commentary",
                "relaxing game playthrough familiar creator",
                "peaceful video game exploration longplay",
                "cozy gaming no commentary"
            ]
            
        case .spooky:
            return [
                "horror game let's play commentary",
                "scary games full playthrough",
                "psychological horror gameplay creator commentary",
                "creepy indie horror games gameplay",
                "spooky bedtime stories scary stories narration"
            ]

        case .rain:
            return [
                "rain sounds on window for sleeping",
                "heavy rain cozy bedroom ambience",
                "gentle rain nighttime ambience",
                "rain thunderstorm sounds black screen"
            ]

        case .ocean:
            return [
                "ocean waves at night sleep sounds",
                "peaceful beach waves ambience",
                "underwater ocean ambience relaxing",
                "gentle waves tropical beach nighttime"
            ]

        case .fireplace:
            return [
                "cozy fireplace crackling sounds",
                "fireplace winter cabin ambience",
                "wood burning fireplace 4k ambience",
                "rain fireplace cozy room"
            ]

        case .nature:
            return [
                "forest ambience birds nighttime",
                "peaceful nature sounds for sleeping",
                "mountain stream nature ambience",
                "night forest sounds crickets"
            ]

        case .whiteNoise:
            return [
                "white noise deep sleep sounds",
                "brown noise for sleeping",
                "pink noise relaxing sleep",
                "fan noise sleeping ambience"
            ]

        case .asmr:
            return [
                "gentle ASMR for sleep",
                "soft spoken ASMR relaxing",
                "rain ASMR sounds sleep",
                "cozy whispering ASMR"
            ]

        case .sleepMusic:
            return [
                "peaceful ambient sleep music",
                "soft piano music for sleeping",
                "deep sleep relaxing instrumental",
                "calming atmospheric music"
            ]

        case .lofi:
            return [
                "relaxing lofi beats nighttime",
                "sleepy lofi hip hop mix",
                "cozy rainy night lofi",
                "chill instrumental beats for sleep"
            ]

        case .stories:
            return [
                "calm bedtime stories for adults",
                "sleep stories relaxing narration",
                "peaceful bedtime storytelling",
                "soft spoken sleep story"
            ]

        case .cozyRooms:
            return [
                "cozy bedroom ambience rain",
                "warm cabin room ambience fireplace",
                "cozy apartment nighttime ambience",
                "reading room ambience rain"
            ]
        }
    }
}

struct DrowseCustomCategory: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var searchTerms: [String]

    init(
        id: UUID = UUID(),
        name: String,
        searchTerms: [String]
    ) {
        self.id = id
        self.name = name
        self.searchTerms = searchTerms
    }

    var searchQuery: String {
        searchTerms.joined(separator: " | ")
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case playlists = "Playlists"
    case history = "History"
    case you = "You"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home:
            return "house"

        case .playlists:
            return "rectangle.stack"

        case .history:
            return "clock.arrow.circlepath"

        case .you:
            return "person.crop.circle"
        }
    }
}


struct SleepVideo: Identifiable, Hashable, Codable {
    let id: String
    let youtubeID: String
    let title: String
    let channel: String
    let category: SleepCategory
    let subtitleText: String
    let accentSymbol: String
    let customThumbnailURL: URL?

    // New optional metadata. Existing saved videos can decode without it.
    var description: String
    var badgeText: String
    var durationSeconds: Int? = nil
    var publishedAt: Date? = nil
    var channelID: String? = nil
    var channelThumbnailURL: URL? = nil

    var thumbnailURL: URL? {
        customThumbnailURL
        ?? URL(
            string: "https://img.youtube.com/vi/\(youtubeID)/hqdefault.jpg"
        )
    }

    var durationText: String? {
        guard let durationSeconds, durationSeconds > 0 else {
            return nil
        }

        let hours = durationSeconds / 3600
        let minutes = (durationSeconds % 3600) / 60
        let seconds = durationSeconds % 60

        if hours > 0 {
            return "\(hours):\(String(format: "%02d", minutes)):\(String(format: "%02d", seconds))"
        }

        return "\(minutes):\(String(format: "%02d", seconds))"
    }

    var publishedDateText: String? {
        publishedAt?.formatted(
            date: .abbreviated,
            time: .omitted
        )
    }
}

struct VideoComment: Identifiable, Codable, Hashable {
    let id: UUID
    let author: String
    let timeAgo: String
    let text: String

    init(
        id: UUID = UUID(),
        author: String,
        timeAgo: String,
        text: String
    ) {
        self.id = id
        self.author = author
        self.timeAgo = timeAgo
        self.text = text
    }
}
