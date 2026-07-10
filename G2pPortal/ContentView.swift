//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI

struct ContentView: View {
    @State private var viewModel = ProteinViewModel()

    var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            Tab("Search", systemImage: "magnifyingglass", value: 0) {
                SearchView(viewModel: viewModel)
            }

            Tab("Sequence", systemImage: "chart.bar.xaxis", value: 1) {
                SequenceView(viewModel: viewModel)
            }

            Tab("3D View", systemImage: "cube.transparent", value: 2) {
                StructureView(viewModel: viewModel)
            }

            Tab("Landscape", systemImage: "chart.xyaxis.line", value: 3) {
                LandscapeView(viewModel: viewModel)
            }

            Tab("Isoforms", systemImage: "rectangle.split.3x1", value: 4) {
                IsoformView(viewModel: viewModel)
            }

            Tab("Pockets", systemImage: "pill", value: 5) {
                PocketsView(viewModel: viewModel)
            }
        }
        .tint(.g2pAccent)
    }
}
