//
//  ForecastResponse+Mapping.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

/// Maps the raw API shape (`ForecastResponse`) to the app's domain models.
/// All DTO-to-model mapping lives here and nowhere else.
extension WeatherForecast {
    init(from dto: ForecastResponse) throws {
        let d = dto.daily

        // All parallel arrays must have the same length, otherwise indexing by day is unreliable
        guard !d.time.isEmpty,
              d.weatherCode.count == d.time.count,
              d.temperatureMax.count == d.time.count,
              d.temperatureMin.count == d.time.count else {
            throw APIError.invalidData
        }

        // "2026-11-27" -> Date. Parsing and display both use the device time zone,
        // so the weekday labels (Mon/Tue) always match the date string.
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        // Safe reader for optional arrays: null or missing -> 0.
        func value(_ array: [Double?], _ index: Int) -> Double {
            array.indices.contains(index) ? (array[index] ?? 0) : 0
        }
        
        // Reduce hourly snow depth to a per-day maximum.
        // The first 10 characters of "2026-11-27T13:00" ("2026-11-27") match the daily date strings.
         var snowDepthByDay: [String: Double] = [:]
        if let hourly = dto.hourly {
            for (time, depth) in zip(hourly.time, hourly.snowDepth) {
                guard let depth else { continue }   // Skip null hours
                let day = String(time.prefix(10))
                snowDepthByDay[day] = max(snowDepthByDay[day] ?? 0, depth)
            }
        }

        var days: [DailyForecast] = []
        for (i, dateString) in d.time.enumerated() {
            guard let date = formatter.date(from: dateString) else { throw APIError.invalidData }
            days.append(DailyForecast(
                 date: date,
                 tempMax: d.temperatureMax[i],
                 tempMin: d.temperatureMin[i],
                 condition: WeatherCondition(wmoCode: d.weatherCode[i]),
                 precipitationProbability: value(d.precipitationProbabilityMax, i),
                 precipitationSum: value(d.precipitationSum, i),
                 snowfallSum: value(d.snowfallSum, i),
                 windSpeedMax: value(d.windSpeedMax, i),
                 snowDepthMax: snowDepthByDay[dateString]
             ))
        }

        let c = dto.current
        self.current = CurrentWeather(
             temperature: c.temperature,
             feelsLike: c.apparentTemperature,
             high: days[0].tempMax,      // Today's high/low come from the first daily entry
             low: days[0].tempMin,
             condition: WeatherCondition(wmoCode: c.weatherCode),
             isDay: c.isDay == 1         // API sends 1 for day, 0 for night
         )
        self.daily = days
        self.elevation = dto.elevation
    }
}
