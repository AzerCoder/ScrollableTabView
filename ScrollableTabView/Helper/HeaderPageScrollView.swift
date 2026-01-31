//
//  HeaderPageScrollView.swift
//  ScrollableTabView
//
//  Created by A'zamjon Abdumuxtorov on 26/01/26.
//

import SwiftUI

struct PageLabel{
    var title: String
    var symbolImage: String
}

@resultBuilder
struct PageLabelBuilder {
    static func buildBlock(_ components: PageLabel...) -> [PageLabel] {
        components.compactMap({ $0 })
    }
}

struct HeaderPageScrollView<Header:View,Pages:View>: View {
    var displaySymbols: Bool = false
    var header: Header
    var labels: [PageLabel]
    var pages: Pages
    
    init(
        displaySymbols: Bool,
        @ViewBuilder header: @escaping () -> Header,
        @PageLabelBuilder labels: @escaping () -> [PageLabel],
        @ViewBuilder pages: @escaping () -> Pages
    ) {
        self.displaySymbols = displaySymbols
        self.header = header()
        self.labels = labels()
        self.pages = pages()

        let count = labels().count
        self._scrollGeometries = .init(initialValue: .init(repeating: .init(), count: count))
        self._scrollPositions = .init(initialValue: .init(repeating: .init(), count: count))
    }
    
    @State private var activeTab:String?
    @State private var headerHeight: CGFloat = 0
    @State private var scrollGeometries: [ScrollGeometry]
    @State private var scrollPositions: [ScrollPosition]
    
    @State private var mainScrollDisabled: Bool = false
    @State private var mainScrollPhase: ScrollPhase = .idle
    @State private var mainScrollGeometry: ScrollGeometry = .init()
    var body: some View {
        GeometryReader {
            let size = $0.size
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    Group(subviews: pages) { collection in
                        if collection.count != labels.count {
                            Text("Tabviews and labels does not match!")
                                .frame(width: size.width, height: size.height)
                        }else{
                            ForEach(labels,id: \.title) { label in
                                PageScrollView(label: label, size: size, collection: collection)
                            }
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $activeTab)
            .scrollIndicators(.hidden)
            .scrollDisabled(mainScrollDisabled)
            .allowsTightening(mainScrollPhase == .idle)
            .onScrollPhaseChange({ oldPhase, newPhase in
                mainScrollPhase = newPhase
            })
            .onScrollGeometryChange(for: ScrollGeometry.self, of: {
                $0
            }, action: { oldValue, newValue in
                mainScrollGeometry = newValue
            })
            .mask{
                Rectangle()
                    .ignoresSafeArea(.all, edges: .bottom)
            }
            .onAppear{
                guard activeTab == nil else {return}
                activeTab = labels.first?.title
            }
        }
    }
    
    @ViewBuilder
    func PageScrollView(label:PageLabel, size: CGSize, collection:SubviewsCollection) -> some View{
        let index = labels.firstIndex(where: { $0.title == label.title }) ?? 0
        ScrollView(.vertical) {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                ZStack{
                    if activeTab == label.title {
                        header
                            .visualEffect({ content, proxy in
                                content
                                    .offset(x: -proxy.frame(in: .scrollView(axis: .horizontal )).minX )
                                    
                            })
                            .onGeometryChange(for: CGFloat.self) {
                                $0.size.height
                            } action: { newValue in
                                headerHeight = newValue
                            }
                            .transition(.identity)
                    }else{
                       Rectangle()
                            .foregroundStyle(.clear)
                            .frame(height: headerHeight)
                            .transition(.identity)
                    }
                }
                .simultaneousGesture(horizontalScrollDisabledGesture)

                Section{
                    collection[index]
                        .frame(minHeight: size.height-40, alignment: .top)
                } header: {
                    ZStack{
                        if activeTab == label.title {
                            CustomTabBar()
                                .visualEffect({ content, proxy in
                                    content
                                        .offset(x: -proxy.frame(in: .scrollView(axis: .horizontal )).minX )
                                        
                                })
                                .transition(.identity)
                        }else{
                            Rectangle()
                                .foregroundStyle(.clear)
                                .frame(height: 40)
                                .transition(.identity)
                        }
                    }
                    .simultaneousGesture(horizontalScrollDisabledGesture)
                }
            }
            
        }
        .onScrollGeometryChange(for: ScrollGeometry.self, of: {
            $0
        }, action: { oldValue, newValue in
            scrollGeometries[index] = newValue
            
            if newValue.offsetY < 0 {
                resetScrollViews(label)
            }
        })
        .scrollPosition($scrollPositions[index])
        .onScrollPhaseChange({ oldPhase, newPhase in
            let geometry = scrollGeometries[index]
            let maxOffset = min(geometry.offsetY,headerHeight)
            
            if newPhase == .idle && maxOffset <= headerHeight {
                updateOtherScrollViews(label, to: maxOffset)
            }
            
            if newPhase == .idle && mainScrollDisabled{
                mainScrollDisabled = false
            }
         })
        .frame(width: size.width)
        .scrollClipDisabled()
    }
    
    @ViewBuilder
    func CustomTabBar()-> some View{
        let progress = mainScrollGeometry.offsetX / mainScrollGeometry.containerSize.width
        
        VStack(alignment:.leading ,spacing: 4) {
            HStack(spacing: 0) {
                ForEach(labels,id: \.title) { label in
                    Group{
                        if displaySymbols {
                            Image(systemName: label.symbolImage)
                        }else{
                            Text(label.title)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(activeTab == label.title ? Color.primary : .gray)
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.25)){
                            activeTab = label.title
                        }
                    }
                }
            }
            
            Capsule()
                .frame(width: 50, height: 3)
                .containerRelativeFrame(.horizontal) { value, _ in
                    return value / CGFloat(labels.count)
                }
                .visualEffect { content, proxy in
                    content
                        .offset(x: proxy.size.width * progress)
                }
           
        }
        .frame(height: 40)
        .background(.background)
        .zIndex(1)
    }
    
    var horizontalScrollDisabledGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in
                mainScrollDisabled = true
            }
            .onEnded { _ in
                mainScrollDisabled = false
            }
    }
    
    func resetScrollViews(_ from: PageLabel){
        for index in labels.indices {
            let label = labels[index]
            
            if label.title != from.title {
                scrollPositions[index].scrollTo(y: 0 )
            }
        }
    }
    
    func updateOtherScrollViews(_ from: PageLabel ,to: CGFloat){
        for index in labels.indices {
            let label = labels[index]
            let offset = scrollGeometries[index].offsetY
            
            let wantsUpdate = offset < headerHeight || to < headerHeight
            
            if wantsUpdate && label.title != from.title {
                scrollPositions[index].scrollTo(y: to )
            }
        }
    }
    
}

#Preview {
    ContentView()
}


extension ScrollGeometry{
    init(){
        self.init(contentOffset: .zero, contentSize: .zero, contentInsets: .init(.zero), containerSize: .zero)
    }
    
    var offsetY: CGFloat {
        contentOffset.y + contentInsets.top
    }
    
    var offsetX: CGFloat {
        contentOffset.x + contentInsets.leading
    }
}
