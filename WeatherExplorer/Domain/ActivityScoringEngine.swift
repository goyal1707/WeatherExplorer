//
//  ActivityScoringEngine.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

struct ActivityScoringEngine {

    /// Isse upar ki jagah ko inland maante hain (Forecast API mein coast ka flag nahi hota).
    private let coastalMaxElevation = 30.0   // meters

    // MARK: - Public API

    /// Chaaron activities, best se worst (N/A sabse neeche).
    func rankedScores(forecast: [DailyForecast], elevation: Double?) -> [ActivityScore] {
        ActivityType.allCases
            .map { activityScore($0, forecast: forecast, elevation: elevation) }
            .sorted {
                let a = $0.score ?? -1, b = $1.score ?? -1
                return a != b ? a > b : $0.activity.title < $1.activity.title
            }
    }

    /// Ek activity, ek din. `nil` = score nahi nikal sakte (e.g. inland par surfing).
    func dayScore(_ activity: ActivityType, day: DailyForecast, elevation: Double?) -> Double? {
        let raw: Double?
        switch activity {
        case .skiing:             raw = skiing(day)
        case .surfing:            raw = surfing(day, elevation: elevation)
        case .outdoorSightseeing: raw = outdoor(day)
        case .indoorSightseeing:  raw = indoor(day)
        }
        return raw.map { (min(max($0, 0), 10) * 10).rounded() / 10 }   // 0...10, 1 decimal
    }

    // MARK: - Per-activity rules (points system: base se shuru, bonus/penalty lagao)

    /// SKIING: pehle 2 gates (barf hai? thand hai?), phir points.
    private func skiing(_ d: DailyForecast) -> Double {
        let snowOnGroundCm = (d.snowDepthMax ?? 0) * 100   // API meters mein deti hai
        let freshSnowCm = d.snowfallSum                    // API cm mein deti hai

        // Gate 1: barf nahi to skiing nahi.
        guard snowOnGroundCm >= 5 || freshSnowCm >= 2 else { return 0 }
        // Gate 2: 10°C se garam to barf pighalti hai.
        guard d.tempMax < 10 else { return 0 }

        // Base: zameen par kitni barf hai.
        // (Thresholds chhote hain kyunki model ki depth village point ki hoti hai, resort ke upar se kam.)
        var score: Double
        switch snowOnGroundCm {
        case 30...:   score = 7
        case 15..<30: score = 5
        case 5..<15:  score = 3
        default:      score = 2      // zameen par kam barf, sirf taaza snowfall
        }

        // Bonus: taaza barf aur thand (powder achha rehta hai).
        if freshSnowCm >= 10 { score += 2 } else if freshSnowCm >= 2 { score += 1 }
        if d.tempMax <= 2 { score += 1 }

        // Penalty: tez hawa mein lifts band hote hain.
        if d.windSpeedMax > 50 { score -= 4 } else if d.windSpeedMax > 30 { score -= 2 }

        return score
    }

    /// SURFING (ESTIMATE): wave height nahi hai, isliye wind ko proxy maante hain.
    /// Inland ya elevation unknown -> nil (N/A). Max 7 isliye ki bina wave data ke "excellent" nahi bol sakte.
    private func surfing(_ d: DailyForecast, elevation: Double?) -> Double? {
        guard let elevation, elevation <= coastalMaxElevation else { return nil }
        if d.condition == .thunderstorm { return 0 }     // bijli + samundar = khatarnaak

        // Base: wind speed (km/h) se waves ka andaza.
        var score: Double
        switch d.windSpeedMax {
        case ..<8:    score = 0      // flat, waves nahi
        case 8..<15:  score = 3
        case 15..<20: score = 5
        case 20...35: score = 7      // ideal
        case 35..<50: score = 4      // choppy
        default:      score = 1      // blown out
        }

        // Penalty: bahut barish, ya thandi hawa.
        if d.precipitationSum > 10 { score -= 1 }
        if d.tempMax < 15 { score -= 1 }

        // TODO: wind direction (offshore vs onshore) nahi dekh rahe, sirf speed.
        return score
    }

    /// OUTDOOR SIGHTSEEING: 10 se shuru, jo cheez kharab hai uske points kaato.
    private func outdoor(_ d: DailyForecast) -> Double {
        var score = 10.0

        // Temperature: 15-30°C comfortable.
        if d.tempMax < 5 || d.tempMax > 38 { score -= 4 }
        else if d.tempMax < 15 || d.tempMax > 30 { score -= 2 }

        // Barish (mm), na ho to probability dekho.
        if d.precipitationSum > 10 { score -= 4 }
        else if d.precipitationSum > 2 { score -= 2 }
        else if d.precipitationProbability > 50 { score -= 1 }

        // Hawa.
        if d.windSpeedMax > 50 { score -= 3 } else if d.windSpeedMax > 30 { score -= 1 }

        // Mausam ki kism.
        switch d.condition {
        case .thunderstorm: score -= 5
        case .rain:         score -= 3
        case .snow, .fog:   score -= 2
        case .drizzle:      score -= 1
        default:            break
        }

        return score
    }

    /// INDOOR SIGHTSEEING: outdoor 10 ho to indoor 6, outdoor 0 ho to indoor 10.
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

        guard best.score >= 5 else { return phrase + estimate + "." }
        let day = best.date.formatted(.dateTime.weekday(.abbreviated))
        return "\(phrase)\(estimate). Best day: \(day)."
    }
}
