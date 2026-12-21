// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// The first screen. A placeholder until the first feature lands.
struct RootView: View {
    var body: some View {
        ContentUnavailableView("Lanita", systemImage: "checklist",
                               description: Text("Nothing here yet."))
    }
}

#Preview {
    RootView()
}
