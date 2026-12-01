//
//  SwiftUIView.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import SwiftUI

struct SearchBarView: View {
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
            TextField("Search city or town...", text: $text)
                .focused(isFocused)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit { isFocused.wrappedValue = false }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial, in: Capsule())
    }
}
