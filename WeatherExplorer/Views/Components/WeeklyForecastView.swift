//
//  WeeklyForecastView.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import SwiftUI

struct WeeklyForecastView: View {
    let days: [DailyForecast]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("7-Day Forecast", systemImage: "calendar")
                .font(.headline)

            HStack {
                ForEach(days) { day in
                    VStack(spacing: 8) {
                        Text(day.date.formatted(.dateTime.weekday(.abbreviated)))
                            .font(.caption)
                        Image(systemName: day.condition.symbolName)
                            .symbolRenderingMode(.multicolor)
                            .font(.title3)
                        // Rounded before Int conversion so 24.6 shows as 25, not 24
                        Text("\(Int(day.tempMax.rounded()))°/\(Int(day.tempMin.rounded()))°")
                            .font(.caption2.bold())
                    }
                    // Equal width per day so the 7 columns stay evenly spaced
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28))
    }
}
