//  SearchFilters.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-12.

import Foundation

struct SearchFilters: Equatable {
    enum Scope: String, CaseIterable, Identifiable {
        case videos = "Videos"
        case channels = "Channels"

        var id: String { rawValue }
    }

    enum Duration: String, CaseIterable, Identifiable {
        case any = "Any length"
        case short = "Under 4 minutes"
        case medium = "4–20 minutes"
        case long = "Over 20 minutes"

        var id: String { rawValue }

        var apiValue: String? {
            switch self {
            case .any: return nil
            case .short: return "short"
            case .medium: return "medium"
            case .long: return "long"
            }
        }
    }

    enum UploadDate: String, CaseIterable, Identifiable {
        case any = "Any time"
        case hour = "Last hour"
        case today = "Today"
        case week = "This week"
        case month = "This month"
        case year = "This year"

        var id: String { rawValue }

        var publishedAfter: Date? {
            let calendar = Calendar.current
            let now = Date()

            switch self {
            case .any:
                return nil
            case .hour:
                return calendar.date(byAdding: .hour, value: -1, to: now)
            case .today:
                return calendar.startOfDay(for: now)
            case .week:
                return calendar.date(byAdding: .day, value: -7, to: now)
            case .month:
                return calendar.date(byAdding: .month, value: -1, to: now)
            case .year:
                return calendar.date(byAdding: .year, value: -1, to: now)
            }
        }
    }

    enum Sort: String, CaseIterable, Identifiable {
        case relevance = "Relevance"
        case newest = "Upload date"
        case rating = "Rating"
        case views = "View count"

        var id: String { rawValue }

        var apiValue: String {
            switch self {
            case .relevance: return "relevance"
            case .newest: return "date"
            case .rating: return "rating"
            case .views: return "viewCount"
            }
        }
    }

    nonisolated init() {}

    var scope: Scope = .videos
    var duration: Duration = .any
    var uploadDate: UploadDate = .any
    var sort: Sort = .relevance

    nonisolated init(
        scope: Scope = .videos,
        duration: Duration = .any,
        uploadDate: UploadDate = .any,
        sort: Sort = .relevance
    ) {
        self.scope = scope
        self.duration = duration
        self.uploadDate = uploadDate
        self.sort = sort
    }
}
