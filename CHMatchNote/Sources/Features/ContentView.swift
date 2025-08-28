//
//  ContentView.swift
//  CHMatchNote
//
//  Created by vp on 21/8/25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Text(shared.contentJson)
                .onTapGesture(count: 2) {
                    UIPasteboard.general.string = shared.contentJson
                    let generator = UIImpactFeedbackGenerator(style: .heavy)
                    generator.prepare()
                    generator.impactOccurred()
                }
        }
        .background(.black)
        .padding()
    }
}

#Preview {
    ContentView()
}
