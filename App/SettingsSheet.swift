// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The sheet the settings button opens. It shows its title, Settings, and a Done button that
/// closes it.
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: Tokens.Dimension.space16) {
            SheetHeader("Settings", confirm: HeaderAction("Done") { dismiss() })
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Tokens.Dimension.space24)
        .padding(.top, Tokens.Dimension.space8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tokens.Theme.bgSheet)
        .presentationDragIndicator(.hidden)
    }
}

#Preview {
    SettingsSheet()
}
