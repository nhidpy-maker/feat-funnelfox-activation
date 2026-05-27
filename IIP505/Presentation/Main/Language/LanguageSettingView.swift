//
//  LanguageSettingView.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

import SwiftUI

struct LanguageSettingView: View {
    @State private var viewModel: LanguageSettingViewModel
    @FocusState private var isSearchFocused: Bool
    @State private var keyboardHeight: CGFloat = 0
    let onBack: () -> Void
    let onSelect: (LanguageItem) -> Void

    init(
        viewModel: LanguageSettingViewModel,
        onBack: @escaping () -> Void,
        onSelect: @escaping (LanguageItem) -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onBack = onBack
        self.onSelect = onSelect
    }

    var body: some View {
        ZStack(alignment: .top) {
            Image("img_background_explore")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 16) {
                BaseTopBar(
                    title: viewModel.languageType.title,
                    leading: {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(AppColor.textPrimary)
                        }
                    }
                )

                LanguageSearchBar(text: $viewModel.searchText, isFocused: $isSearchFocused)

                if viewModel.filteredLanguages.isEmpty {
                    Spacer()
                    Text("No results for \"\(viewModel.searchText)\"")
                        .font(AppFont.custom(size: 15, weight: .regular, relativeTo: .subheadline))
                        .foregroundStyle(Color(hex: "A7A7A7"))
                    Spacer()
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 15) {
                            ForEach(viewModel.filteredLanguages) { item in
                                LanguageRowView(
                                    item: item,
                                    isSelected: item.id == viewModel.selectedId,
                                    onTap: {
                                        viewModel.select(item)
                                        onSelect(item)
                                    }
                                )
                            }
                        }
                        .padding(.bottom, keyboardHeight > 0 ? keyboardHeight : 20)
                    }
                    .scrollDismissesKeyboard(.immediately)
                }
            }
            .safeAreaPadding(.top)
            .padding(.horizontal, 16)
            .padding(.vertical, 5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.keyboard)
        .navigationBarBackButtonHidden(true)
        .simultaneousGesture(
            TapGesture().onEnded {
                isSearchFocused = false
            }
        )
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { notification in
            guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                keyboardHeight = frame.height
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.easeOut(duration: 0.25)) {
                keyboardHeight = 0
            }
        }
    }
}

#Preview("Target Language") {
    LanguageSettingView(
        viewModel: LanguageSettingViewModel(
            languageType: .target,
            selectedId: "US"
        ),
        onBack: {},
        onSelect: { _ in }
    )
}

#Preview("Native Language") {
    LanguageSettingView(
        viewModel: LanguageSettingViewModel(
            languageType: .native,
            selectedId: "VN"
        ),
        onBack: {},
        onSelect: { _ in }
    )
}

#Preview("Japanese selected") {
    LanguageSettingView(
        viewModel: LanguageSettingViewModel(
            languageType: .target,
            selectedId: "JP"
        ),
        onBack: {},
        onSelect: { _ in }
    )
}
