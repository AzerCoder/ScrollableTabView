//
//  ContentView.swift
//  ScrollableTabView
//
//  Created by A'zamjon Abdumuxtorov on 26/01/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        HeaderPageScrollView(displaySymbols: false) {
            RoundedRectangle(cornerRadius: 30)
                .fill(.blue.gradient)
                .frame(height: 100)
                .padding()
        } labels: {
            PageLabel(title: "Posts", symbolImage: "square.grid.3x3.fill")
            PageLabel(title: "Reels", symbolImage: "photo.stack.fill")
            PageLabel(title: "Tagged", symbolImage: "person.crop.fill")
        } pages: {
            
            DummyView(.red, count: 20)
                
            DummyView(.green, count: 20)
            
            DummyView(.orange, count: 20)
        }

    }
    
    @ViewBuilder
    private func DummyView(_ color: Color, count: Int) -> some View {
        LazyVStack(spacing: 12) {
            ForEach(0..<count, id: \.self) { index in
                RoundedRectangle(cornerRadius: 12)
                    .fill(color)
                    .frame(height: 45)
            }
        }
        .padding()
    }
        
}

#Preview {
    ContentView()
}
