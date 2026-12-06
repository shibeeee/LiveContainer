//
//  LCAppFolders.swift
//  LiveContainerSwiftUI
//
//  Named folders for grouping apps in My Apps (LiveContainer#283). Off unless App Folders is turned on
//  in Settings. Folders only change how the list is shown: apps stay where they are installed.
//

import Foundation
import UIKit

final class LCAppFolderManager: ObservableObject {
    static let shared = LCAppFolderManager()

    static let enabledKey = "LCAppFoldersEnabled"
    private static let foldersKey = "LCAppFolders"
    private static let assignmentsKey = "LCAppFolderAssignments"
    private static let collapsedKey = "LCAppFoldersCollapsed"

    // in the order they were created
    @Published private(set) var folders: [String]
    // app bundle folder name (relativeBundlePath) -> folder name
    @Published private(set) var assignments: [String: String]
    @Published private(set) var collapsed: Set<String>

    static var isEnabled: Bool {
        LCUtils.appGroupUserDefault.bool(forKey: enabledKey)
    }

    private init() {
        let defaults = LCUtils.appGroupUserDefault
        folders = defaults.stringArray(forKey: Self.foldersKey) ?? []
        assignments = defaults.dictionary(forKey: Self.assignmentsKey) as? [String: String] ?? [:]
        collapsed = Set(defaults.stringArray(forKey: Self.collapsedKey) ?? [])
    }

    private func save() {
        let defaults = LCUtils.appGroupUserDefault
        defaults.set(folders, forKey: Self.foldersKey)
        defaults.set(assignments, forKey: Self.assignmentsKey)
        defaults.set(Array(collapsed), forKey: Self.collapsedKey)
    }

    private static func key(for app: LCAppModel) -> String? {
        app.appInfo.relativeBundlePath
    }

    func folder(for app: LCAppModel) -> String? {
        guard let key = Self.key(for: app), let folder = assignments[key], folders.contains(folder) else {
            return nil
        }
        return folder
    }

    func move(_ app: LCAppModel, to folder: String?) {
        guard let key = Self.key(for: app) else {
            return
        }
        if let folder, folders.contains(folder) {
            assignments[key] = folder
        } else {
            assignments.removeValue(forKey: key)
        }
        save()
    }

    // after an app is uninstalled, so a later app installed under the same folder name starts outside folders
    func forget(_ app: LCAppModel) {
        guard let key = Self.key(for: app), assignments.removeValue(forKey: key) != nil else {
            return
        }
        save()
    }

    // Returns the folder's name, or nil if the name is empty. An existing folder with the same name is reused.
    @discardableResult
    func createFolder(named rawName: String) -> String? {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            return nil
        }
        if !folders.contains(name) {
            folders.append(name)
            save()
        }
        return name
    }

    func renameFolder(_ folder: String, to rawName: String) {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != folder, let index = folders.firstIndex(of: folder) else {
            return
        }
        if folders.contains(name) {
            // renaming onto an existing folder merges the two
            folders.remove(at: index)
        } else {
            folders[index] = name
        }
        for (key, value) in assignments where value == folder {
            assignments[key] = name
        }
        if collapsed.remove(folder) != nil {
            collapsed.insert(name)
        }
        save()
    }

    // The folder's apps go back to the main list; nothing is uninstalled.
    func deleteFolder(_ folder: String) {
        folders.removeAll { $0 == folder }
        assignments = assignments.filter { $0.value != folder }
        collapsed.remove(folder)
        save()
    }

    func isCollapsed(_ folder: String) -> Bool {
        collapsed.contains(folder)
    }

    func toggleCollapsed(_ folder: String) {
        if collapsed.remove(folder) == nil {
            collapsed.insert(folder)
        }
        save()
    }

    // "Move to Folder" for an app's long-press menu.
    func moveMenu(for app: LCAppModel, presentingFrom viewController: UIViewController) -> UIMenu {
        let current = folder(for: app)
        var children: [UIMenuElement] = [
            UIAction(title: "lc.common.none".loc, state: current == nil ? .on : .off) { [weak self] _ in
                self?.move(app, to: nil)
            }
        ]
        children += folders.map { folder in
            UIAction(title: folder, image: UIImage(systemName: "folder"), state: folder == current ? .on : .off) { [weak self] _ in
                self?.move(app, to: folder)
            }
        }
        children.append(UIAction(title: "lc.appList.folders.new".loc, image: UIImage(systemName: "folder.badge.plus")) { [weak self, weak viewController] _ in
            guard let viewController else {
                return
            }
            self?.promptForFolderName(initialName: "", presentingFrom: viewController) { name in
                if let folder = self?.createFolder(named: name) {
                    self?.move(app, to: folder)
                }
            }
        })
        return UIMenu(title: "lc.appList.folders.moveTo".loc, image: UIImage(systemName: "folder"), children: children)
    }

    func promptForFolderName(initialName: String, presentingFrom viewController: UIViewController, completion: @escaping (String) -> Void) {
        let alert = UIAlertController(title: "lc.appList.folders.namePrompt".loc, message: nil, preferredStyle: .alert)
        alert.addTextField { textField in
            textField.text = initialName
            textField.autocapitalizationType = .words
            textField.clearButtonMode = .whileEditing
        }
        alert.addAction(UIAlertAction(title: "lc.common.cancel".loc, style: .cancel))
        alert.addAction(UIAlertAction(title: "lc.common.ok".loc, style: .default) { [weak alert] _ in
            completion(alert?.textFields?.first?.text ?? "")
        })
        viewController.present(alert, animated: true)
    }
}
