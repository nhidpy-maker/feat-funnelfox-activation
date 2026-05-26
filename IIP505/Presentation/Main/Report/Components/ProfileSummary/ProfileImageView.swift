//
//  ProfileImageView.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct ProfileImageView: View {
    let profileImageURL: String?   // nil or empty → falls back to local default asset
    var size: CGFloat = 100
    let onEditImage: () -> Void

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if let urlStr = profileImageURL,
                   !urlStr.isEmpty,
                   let url = URL(string: urlStr) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            Image("img_default_avt").resizable().scaledToFit()
                        }
                    }
                } else {
                    Image("img_default_avt").resizable().scaledToFit()
                }
            }
            .clipShape(Circle())

            Button(action: onEditImage) {
                Image("ic_edit")
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(.white)
                    .frame(width: size * 0.2, height: size * 0.2)
                    .padding(size * 0.1)
                    .background(
                        Circle().fill(Color(hex: "3EA5EF"))
                            .shadow(color: .black.opacity(0.2), radius: 0, x: -4, y: -4)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(width: size, height: size)
    }
}

#Preview {
    VStack(spacing: 40) {
        ProfileImageView(profileImageURL: nil, onEditImage: {})
        ProfileImageView(profileImageURL: "", size: 72, onEditImage: {})
        ProfileImageView(profileImageURL: nil, size: 56, onEditImage: {})
    }
    .padding()
}
