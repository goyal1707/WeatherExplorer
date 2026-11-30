//
//  ActivityScoringEngine.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

/// Rule-based scoring engine. Each activity starts from a base score, then bonuses and penalties
/// are applied per day. Scores are averaged across the forecast window.
struct ActivityScoringEngine {

    /// Places above this elevation are treated as inland (the forecast API has no coastal flag).
    private let coastalMaxElevation = 30.0   // meters

    // MARK: - Public API

    /// All activities, best to worst. Activities with no score (N/A) sort last; ties break alphabetically.
    func rankedScores(forecast: [DailyForecast], elevation: Double?) -> [ActivityScore] {
        ActivityType.allCases
            .map { activityScore($0, forecast: forecast, elevation: elevation) }
            .sorted {
                let a = $0.score ?? -1, b = $1.score ?? -1
                return a != b ? a > b : $0.activity.title < $1.activity.title
            }
    }

    /// Score for one activity on one day. `nil` means no score is possible (e.g. surfing inland).
    func dayScore(_ activity: ActivityType, day: DailyForecast, elevation: Double?) -> Double? {
        let raw: Double?
        switch activity {
        case .skiing:             raw = skiing(day)
        case .surfing:            raw = surfing(day, elevation: elevation)
        case .outdoorSightseeing: raw = outdoor(day)
        case .indoorSightseeing:  raw = indoor(day)
        }
        // Clamp to 0...10 because bonuses and penalties can push the raw score out of range
        return raw.map { (min(max($0, 0), 10) * 10).rounded() / 10 }   // 1 decimal
    }

    // MARK: - Per-activity rules

    /// SKIING: two hard gates (is there snow? is it cold enough?), then a points system.
    private func skiing(_ d: DailyForecast) -> Double {
        let snowOnGroundCm = (d.snowDepthMax ?? 0) * 100   // API returns meters
        let freshSnowCm = d.snowfallSum                    // API returns cm

        // Gate 1: no snow, no skiing
        guard snowOnGroundCm >= 5 || freshSnowCm >= 2 else { return 0 }
        // Gate 2: above 10°C the snow melts
        guard d.tempMax < 10 else { return 0 }

        // Base score from snow depth. Thresholds are low on purpose: the model reports depth
        // at the village point, which is lower than at the resort higher up.
        var score: Double
        switch snowOnGroundCm {
        case 30...:   score = 7
        case 15..<30: score = 5
        case 5..<15:  score = 3
        default:      score = 2      // Little snow on the ground, only fresh snowfall
        }

        // Bonus: fresh snow and cold temperatures keep powder in good condition
        if freshSnowCm >= 10 { score += 2 } else if freshSnowCm >= 2 { score += 1 }
        if d.tempMax <= 2 { score += 1 }

        // Penalty: strong wind closes lifts
        if d.windSpeedMax > 50 { score -= 4 } else if d.windSpeedMax > 30 { score -= 2 }

        return score
    }

    /// SURFING (ESTIMATE): no wave height is available, so wind speed is used as a proxy.
    /// Inland or unknown elevation returns nil (N/A). Capped at 7 because without wave data
    /// the result cannot honestly be called "excellent".
    private func surfing(_ d: DailyForecast, elevation: Double?) -> Double? {
        guard let elevation, elevation <= coastalMaxElevation else { return nil }
        if d.condition == .thunderstorm { return 0 }     // Lightning over open water is dangerous

        // Base score: estimate wave quality from wind speed (km/h)
        var score: Double
        switch d.windSpeedMax {
        case ..<8:    score = 0      // Flat, no waves
        case 8..<15:  score = 3
        case 15..<20: score = 5
        case 20...35: score = 7      // Ideal
        case 35..<50: score = 4      // Choppy
        default:      score = 1      // Blown out
        }

        // Penalty: heavy rain or cold weather
        if d.precipitationSum > 10 { score -= 1 }
        if d.tempMax < 15 { score -= 1 }

        return score
    }

    /// OUTDOOR SIGHTSEEING: start at 10 and subtract points for each unfavorable condition.
    private func outdoor(_ d: DailyForecast) -> Double {
        var score = 10.0

        // Temperature: 15-30°C is comfortable
        if d.tempMax < 5 || d.tempMax > 38 { score -= 4 }
        else if d.tempMax < 15 || d.tempMax > 30 { score -= 2 }

        // Rain amount (mm) takes priority; probability only counts when the amount is low
        if d.precipitationSum > 10 { score -= 4 }
        else if d.precipitationSum > 2 { score -= 2 }
        else if d.precipitationProbability > 50 { score -= 1 }

        if d.windSpeedMax > 50 { score -= 3 } else if d.windSpeedMax > 30 { score -= 1 }

        switch d.condition {
        case .thunderstorm: score -= 5
        case .rain:         score -= 3
        case .snow, .fog:   score -= 2
        case .drizzle:      score -= 1
        default:            break
        }

        return score
    }

    /// INDOOR SIGHTSEEING: inverse of outdoor. Outdoor 10 gives indoor 6; outdoor 0 gives indoor 10.
    /// Never below 6, since indoor plans stay reasonable even in perfect weather.
    private func indoor(_ d: DailyForecast) -> Double {
        6 + 0.4 * (10 - outdoor(d))
    }

    // MARK: - 7-day aggregation

    private func activityScore(_ activity: ActivityType,
                               forecast: [DailyForecast],
                               elevation: Double?) -> ActivityScore {
        let days: [DayScore] = forecast.compactMap { day in
            dayScore(activity, day: day, elevation: elevation)
                .map { DayScore(date: day.date, score: $0) }
        }

        // No day produced a score, so the activity is N/A for this location
        guard let best = days.max(by: { $0.score < $1.score }) else {
            let reason = activity == .surfing ? "Not a coastal location." : "Not available."
            return ActivityScore(activity: activity, score: nil, summary: reason)
        }

        let average = days.map(\.score).reduce(0, +) / Double(days.count)
        let rounded = (average * 10).rounded() / 10
        return ActivityScore(activity: activity,
                             score: rounded,
                             summary: summary(for: activity, average: rounded, best: best),
                             dailyScores: days)
    }

    private func summary(for activity: ActivityType, average: Double, best: DayScore) -> String {
        if activity == .skiing && average < 0.5 { return "No snow or too warm to ski." }

        let phrase: String
        switch average {
        case 8...:  phrase = "Excellent conditions"
        case 5..<8: phrase = "Decent conditions"
        default:    phrase = "Poor conditions"
        }
        let estimate = activity == .surfing ? " (est.)" : ""

        // Only mention a best day if it is actually good
        guard best.score >= 5 else { return phrase + estimate + "." }
        let day = best.date.formatted(.dateTime.weekday(.abbreviated))
        return "\(phrase)\(estimate). Best day: \(day)."
    }
}
