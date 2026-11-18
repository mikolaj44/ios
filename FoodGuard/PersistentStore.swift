import Foundation
import SwiftUI
import Combine

class PersistentStore<T: Codable & Identifiable>: ObservableObject {
    @Published private(set) var storageError: String?
    private var canSave = true
    @Published
    var items: [T] = [] {
        didSet {
            saveToDisk()
        }
    }
    
    private let fileName: String
    
    init(fileName: String, defaultItems: [T] = []) {
        self.fileName = fileName
        
        // for debugging
        if let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            print("Persistent store path: \(documentsURL.path)")
        }
        
        loadFromDisk(defaultItems: defaultItems)
    }
    
    private func fileURL() throws -> URL {
        try FileManager.default.url(
            for: .documentDirectory,
               in: .userDomainMask,
               appropriateFor: nil,
               create: true
        )
            .appendingPathComponent(fileName)
    }
    
    func saveToDisk() {
        guard canSave else { return }
        do {
            let data = try JSONEncoder().encode(items)
            let url = try fileURL()
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            storageError = nil
        } catch {
            storageError = "Nie udało się zapisać danych. \(error.localizedDescription)"
            print("Failed to save \(fileName): \(error)")
        }
    }
    
    private func loadFromDisk(defaultItems: [T]) {
        do {
            let url = try fileURL()
            
            if FileManager.default.fileExists(atPath: url.path) {
                let data = try Data(contentsOf: url)
                items = try JSONDecoder().decode([T].self, from: data)
            } else {
                items = defaultItems
                
                if !defaultItems.isEmpty {
                    saveToDisk()
                }
            }
        } catch {
            canSave = false
            storageError = "Nie udało się odczytać \(fileName). Oryginalny plik zachowano. \(error.localizedDescription)"
            items = []
        }
    }
}
