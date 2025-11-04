//
//  PasskeysPOCApp.swift
//  PasskeysPOC
//
//  Created by Krish U on 04/11/25.
//

import SwiftUI

@main
struct PasskeysPOCApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
