//
//  ActivityScore.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

/// Suitability band for a score. The UI maps each level to a color (see the ScoreLevel color extension).
enum ScoreLevel {
    case excellent   // 8 or above
    case good        // 5 up to (not including) 8
    case poor        // below 5
    case notApplicable
}

/// Score (0...10) for a single day and a single activity.
struct DayScore: Identifiable {
    let date: Date
    let score: Double
    var id: Date { date }
}

/// Final result for one activity: the 7-day average plus the per-day scores.
struct ActivityScore: Identifiable {
    let activity: ActivityType
    /// 7-day average, 0...10. `nil` means the activity is not possible at this location or data is unavailable.
    let score: Double?
    /// Short description, e.g. "Excellent conditions. Best day: Sat."
    let summary: String
    /// Per-day scores. Not shown in the UI yet; kept for a future drill-down.
    var dailyScores: [DayScore] = []

    var id: String { activity.id }

    // Thresholds here must stay in sync with the ScoreLevel ranges above
    var level: ScoreLevel {
        guard let score else { return .notApplicable }
        switch score {
        case 8...: return .excellent
        case 5..<8: return .good
        default: return .poor
        }
    }
}
