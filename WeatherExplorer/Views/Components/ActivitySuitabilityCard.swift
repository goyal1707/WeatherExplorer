//
//  ActivitySuitabilityCard.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import SwiftUI

struct ActivitySuitabilityCard: View {
    let scores: [ActivityScore]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Activity Suitability", systemImage: "chart.bar.fill")
                    .font(.title3.bold())
                Spacer()
                Text("Next 7 days")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ForEach(scores) { item in
                ActivityRowView(item: item)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28))
    }
}
