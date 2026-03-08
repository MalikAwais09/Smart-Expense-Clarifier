//
//  SmartExpenseClarifierApp.swift
//  SmartExpenseClarifier
//
//  Created by Malik Awais on 28/1/2026.
//

import SwiftUI

@main
struct SmartExpenseClarifierApp: App {
    private let storageService = StorageService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.light)
                .environment(\.managedObjectContext, storageService.context)
        }
    }
}

