//  DrowsePersistance.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import Foundation

struct DrowseSavedState: Codable {
    var historyVideos: [SleepVideo] = []
    var savedVideoIDs: Set<String> = []
    var followedChannels: Set<String> = []
    var likedVideoIDs: Set<String> = []
    var dislikedVideoIDs: Set<String> = []
    var historyWatchDates: [String: Date]? = nil
    var selectedCategory: SleepCategory = .forYou
    var categoryCache: [SleepCategory: [SleepVideo]] = [:]
    var nextPageTokens: [SleepCategory: String] = [:]
    var queryVariantIndices: [SleepCategory: Int] = [:]
    var activeSearchQueries: [SleepCategory: String] = [:]
    var lastRefreshDates: [SleepCategory: Date] = [:]
}

enum DrowsePersistence {
    private static let storageKey = "Drowse.SavedState"

    static func load() -> DrowseSavedState {
        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return DrowseSavedState()
        }

        do {
            return try JSONDecoder().decode(
                DrowseSavedState.self,
                from: data
            )
        } catch {
            print("Could not restore Drowse data: \(error)")
            return DrowseSavedState()
        }
    }

    static func save(_ state: DrowseSavedState) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(state)

            UserDefaults.standard.set(
                data,
                forKey: storageKey
            )
        } catch {
            print("Could not save Drowse data: \(error)")
        }
    }
}

enum DrowseQueuePersistence {
    private static let storageKey = "Drowse.PlaybackQueue"

    static func load() -> [SleepVideo] {
        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return []
        }

        do {
            return try JSONDecoder().decode(
                [SleepVideo].self,
                from: data
            )
        } catch {
            print("Could not restore playback queue: \(error)")
            return []
        }
    }

    static func save(_ videos: [SleepVideo]) {
        do {
            let data = try JSONEncoder().encode(videos)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            print("Could not save playback queue: \(error)")
        }
    }
}

enum DrowseCustomCategoryPersistence {
    private static let storageKey = "Drowse.CustomCategories"

    static func load() -> [DrowseCustomCategory] {
        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return []
        }

        do {
            return try JSONDecoder().decode(
                [DrowseCustomCategory].self,
                from: data
            )
        } catch {
            print("Could not load custom categories: \(error)")
            return []
        }
    }

    static func save(_ categories: [DrowseCustomCategory]) {
        do {
            let data = try JSONEncoder().encode(categories)

            UserDefaults.standard.set(
                data,
                forKey: storageKey
            )
        } catch {
            print("Could not save custom categories: \(error)")
        }
    }
}

enum VideoNotesPersistence {
    private static let storageKey = "Drowse.VideoNotes"

    private static func loadAll() -> [String: [VideoComment]] {
        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return [:]
        }

        do {
            return try JSONDecoder().decode(
                [String: [VideoComment]].self,
                from: data
            )
        } catch {
            print("Could not load saved Notes: \(error)")
            return [:]
        }
    }

    static func load(for videoID: String) -> [VideoComment] {
        loadAll()[videoID] ?? []
    }

    static func save(
        _ comments: [VideoComment],
        for videoID: String
    ) {
        var allNotes = loadAll()
        allNotes[videoID] = comments

        do {
            let data = try JSONEncoder().encode(allNotes)

            UserDefaults.standard.set(
                data,
                forKey: storageKey
            )
        } catch {
            print("Could not save Notes: \(error)")
        }
    }
}

// MARK: - User playlists

struct DrowsePlaylist: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var videoIDs: [String]

    init(
        id: UUID = UUID(),
        name: String,
        videoIDs: [String] = []
    ) {
        self.id = id
        self.name = name
        self.videoIDs = videoIDs
    }
}

enum DrowsePlaylistPersistence {
    private static let playlistsKey = "Drowse.UserPlaylists"
    private static let watchLaterKey = "Drowse.WatchLaterCreated"

    static func loadPlaylists() -> [DrowsePlaylist] {
        guard let data = UserDefaults.standard.data(forKey: playlistsKey) else {
            return []
        }

        do {
            return try JSONDecoder().decode(
                [DrowsePlaylist].self,
                from: data
            )
        } catch {
            print("Could not restore playlists: \(error)")
            return []
        }
    }

    static func savePlaylists(_ playlists: [DrowsePlaylist]) {
        do {
            let data = try JSONEncoder().encode(playlists)
            UserDefaults.standard.set(data, forKey: playlistsKey)
        } catch {
            print("Could not save playlists: \(error)")
        }
    }

    static func watchLaterWasCreated() -> Bool {
        UserDefaults.standard.bool(forKey: watchLaterKey)
    }

    static func setWatchLaterCreated(_ created: Bool) {
        UserDefaults.standard.set(created, forKey: watchLaterKey)
    }
}

enum DrowseDiscoveryPersistence {
    private static let storageKey = "Drowse.DiscoverySeenVideoIDs"

    static func load() -> [String: Set<String>] {
        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return [:]
        }

        do {
            return try JSONDecoder().decode(
                [String: Set<String>].self,
                from: data
            )
        } catch {
            print("Could not restore discovery history: \(error)")
            return [:]
        }
    }

    static func save(_ seenIDs: [String: Set<String>]) {
        do {
            let data = try JSONEncoder().encode(seenIDs)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            print("Could not save discovery history: \(error)")
        }
    }
}
