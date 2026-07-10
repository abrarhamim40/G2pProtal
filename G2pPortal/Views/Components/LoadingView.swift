//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI

struct LoadingView: View {
    var message: String = "Loading protein data..."

    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
                .progressViewStyle(.circular)
                .scaleEffect(1.5)
                .tint(.g2pAccent)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(Color.g2pTextMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.g2pBg)
    }
}
