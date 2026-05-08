//
//  ItemTopic.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import SwiftUI

struct TopicItem: View {
    let imageUrl: String
    let title: String
    var status: TypeBade? = nil

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            AsyncImage(url: URL(string: imageUrl)) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                Color.gray.opacity(0.15)
            }
            .frame(width: 150, height: 200)
            .clipped()

            LinearGradient(
                colors: [Color.black.opacity(0), Color.black.opacity(0.6)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: 150, height: 83)

            VStack(alignment: .leading, spacing: 4) {
                if let status {
                    ItemBadge(type: status)
                }

                Text(title)
                    .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
            }
            .padding(.horizontal, 11)
            .padding(.bottom, 11)
        }
        .frame(width: 150, height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .overlay(
            RoundedRectangle(cornerRadius: 9)
                .stroke(Color.white.opacity(0.3), lineWidth: 1)
        )
    }
}

struct ItemCardView: View {
    let imageUrl: String
    let title: String
    var status: TypeBade? = nil

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                AsyncImage(url: URL(string: imageUrl)) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Color.gray.opacity(0.15)
                }
                .frame(width: 172, height: 230)
                .clipped()

                LinearGradient(
                    colors: [Color.black.opacity(0), Color.black.opacity(0.6)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(width: 172, height: 62)

                if let status {
                    ItemCardBadge(type: status)
                        .padding(.leading, 8)
                        .padding(.bottom, 8)
                }
            }
            .frame(width: 172, height: 230)

            Text(title)
                .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Color(red: 0.259, green: 0.259, blue: 0.259))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.ultraThinMaterial)
                .background(Color(red: 238/255, green: 238/255, blue: 238/255).opacity(0.4))
        }
        .frame(width: 172)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white, lineWidth: 1)
        )
    }
}

private struct ItemCardBadge: View {
    let type: TypeBade

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: type.iconName)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(foregroundColor)
            Text(type.rawValue)
                .font(AppFont.custom(size: 11, weight: .medium, relativeTo: .caption2))
                .foregroundStyle(foregroundColor)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(backgroundColor)
        )
        .overlay(
            Capsule().stroke(foregroundColor, lineWidth: 1)
        )
    }

    private var foregroundColor: Color {
        switch type {
        case .premium:
            return Color(red: 254/255, green: 200/255, blue: 67/255)
        case .success:
            return .white
        }
    }

    private var backgroundColor: Color {
        switch type {
        case .premium:
            return Color(red: 98/255, green: 80/255, blue: 37/255).opacity(0.7)
        case .success:
            return Color(red: 0.008, green: 0.874, blue: 0.560).opacity(0.7)
        }
    }
}

struct ItemBadge: View {
    let type: TypeBade

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: type.iconName)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.white)
            Text(type.rawValue)
                .font(AppFont.custom(size: 9, weight: .medium, relativeTo: .caption2))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Capsule().fill(type.backgroundColor))
        .overlay(Capsule().stroke(Color.white.opacity(0.5), lineWidth: 1))
    }
}

enum TypeBade: String {
    case success = "Completed"
    case premium = "Premium"

    var iconName: String {
        switch self {
        case .success: return "checkmark"
        case .premium: return "crown.fill"
        }
    }

    var backgroundColor: Color {
        switch self {
        case .success:
            return Color(red: 0.008, green: 0.874, blue: 0.560).opacity(0.7)
        case .premium:
            return Color(red: 1.0, green: 0.76, blue: 0.03).opacity(0.85)
        }
    }
}

#Preview{
    ItemCardView(
        imageUrl: "https://images.unsplash.com/photo-1493612276216-ee3925520721?q=80&w=764&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D",
        title: "Topic 1 Name Name",
        status: .success
    )
}
