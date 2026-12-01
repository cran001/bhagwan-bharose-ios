import Foundation

public enum WallpaperCategorySupport {
    private struct MutableCategoryEntry {
        let id: String
        let name: String
        let parentId: String?
        var imageCount: Int = 0

        func toWallpaperCategory() -> WallpaperCategory {
            WallpaperCategory(
                id: id,
                name: name,
                parentId: parentId,
                imageCount: imageCount,
                isSelectable: true,
                sortOrder: 0
            )
        }
    }

    public static func matchesSelectedWallpaperCategory(
        image: ImageResourceData,
        selectedCategories: Set<String>,
        categories: [WallpaperCategory] = []
    ) -> Bool {
        if image.isSponsorAd { return false }

        let normalizedSelections = selectedCategories
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if normalizedSelections.isEmpty { return true }

        let resolvedSelectionIds = resolveSelectedWallpaperCategoryIds(
            selections: Set(normalizedSelections),
            categories: categories
        )
        let imageCategoryIds = resolveImageWallpaperCategoryIds(image: image, categories: categories)
        if imageCategoryIds.contains(where: { resolvedSelectionIds.contains($0) }) {
            return true
        }

        let legacyNames = Set([image.category, image.subCategory, image.subSubCategory]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { normalizeToken($0) })

        return normalizedSelections
            .map { normalizeToken($0) }
            .contains { legacyNames.contains($0) }
    }

    public static func buildWallpaperCategories(from images: [ImageResourceData]) -> [WallpaperCategory] {
        let nonSponsored = images.filter { !$0.isSponsorAd }
        var entries: [String: MutableCategoryEntry] = [:]
        var orderedKeys: [String] = []

        for image in nonSponsored {
            let childName = image.category.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !childName.isEmpty else { continue }

            let parentName = image.subCategory?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
            let parentId = parentName.map {
                image.parentCategoryId?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty ?? generatedCategoryId($0)
            }
            let childId = image.categoryId?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty ?? generatedCategoryId(childName)

            if let parentName, let parentId, parentId != childId {
                if entries[parentId] == nil {
                    entries[parentId] = MutableCategoryEntry(id: parentId, name: parentName, parentId: nil)
                    orderedKeys.append(parentId)
                }
                entries[parentId]?.imageCount += 1
            }

            if entries[childId] == nil {
                entries[childId] = MutableCategoryEntry(id: childId, name: childName, parentId: parentId)
                orderedKeys.append(childId)
            }
            entries[childId]?.imageCount += 1
        }

        let list = orderedKeys.compactMap { entries[$0]?.toWallpaperCategory() }
        return sortWallpaperCategoriesHierarchically(list)
    }

    public static func mergeWallpaperCategories(
        primary: [WallpaperCategory],
        secondary: [WallpaperCategory]
    ) -> [WallpaperCategory] {
        var merged: [String: WallpaperCategory] = [:]
        var orderedIds: [String] = []

        for category in (primary + secondary) {
            let id = category.id.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !id.isEmpty else { continue }
            let cleanParent = category.parentId?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
            if let existing = merged[id] {
                merged[id] = WallpaperCategory(
                    id: id,
                    name: existing.name.isEmpty ? category.name : existing.name,
                    parentId: existing.parentId ?? cleanParent,
                    imageCount: max(existing.imageCount, category.imageCount),
                    isSelectable: existing.isSelectable || category.isSelectable,
                    sortOrder: minNonZero(existing.sortOrder, category.sortOrder)
                )
            } else {
                merged[id] = WallpaperCategory(
                    id: id,
                    name: category.name,
                    parentId: cleanParent,
                    imageCount: category.imageCount,
                    isSelectable: category.isSelectable,
                    sortOrder: category.sortOrder
                )
                orderedIds.append(id)
            }
        }
        return sortWallpaperCategoriesHierarchically(orderedIds.compactMap { merged[$0] })
    }

    public static func migrateWallpaperCategorySelections(
        selections: Set<String>,
        categories: [WallpaperCategory]
    ) -> Set<String> {
        if selections.isEmpty { return [] }
        let byId = Dictionary(uniqueKeysWithValues: categories.map { (normalizeToken($0.id), $0) })
        var byName: [String: WallpaperCategory] = [:]
        for cat in categories {
            byName[normalizeToken(cat.name)] = cat
        }
        let validIds = Set(categories.map(\.id))

        var result = Set<String>()
        for raw in selections {
            let selection = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !selection.isEmpty else { continue }
            let normalized = normalizeToken(selection)
            if let resolvedId = byId[normalized]?.id ?? byName[normalized]?.id {
                result.insert(resolvedId)
            } else if validIds.isEmpty {
                result.insert(selection)
            }
        }
        return result
    }

    private static func resolveSelectedWallpaperCategoryIds(
        selections: Set<String>,
        categories: [WallpaperCategory]
    ) -> Set<String> {
        if selections.isEmpty { return [] }
        let byId = Dictionary(uniqueKeysWithValues: categories.map { (normalizeToken($0.id), $0) })
        var byName: [String: WallpaperCategory] = [:]
        for cat in categories {
            byName[normalizeToken(cat.name)] = cat
        }

        let directIds = selections.map { sel -> String in
            let norm = normalizeToken(sel)
            return byId[norm]?.id ?? byName[norm]?.id ?? sel.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if categories.isEmpty { return Set(directIds) }

        var childrenByParent: [String: [String]] = [:]
        for cat in categories {
            if let pid = cat.parentId?.trimmingCharacters(in: .whitespacesAndNewlines), !pid.isEmpty {
                childrenByParent[pid, default: []].append(cat.id)
            }
        }

        var resolved = Set<String>()
        var pending = directIds
        while !pending.isEmpty {
            let id = pending.removeFirst()
            if resolved.insert(id).inserted {
                pending.append(contentsOf: childrenByParent[id] ?? [])
            }
        }
        return resolved
    }

    private static func resolveImageWallpaperCategoryIds(
        image: ImageResourceData,
        categories: [WallpaperCategory]
    ) -> Set<String> {
        var byName: [String: WallpaperCategory] = [:]
        for cat in categories {
            byName[normalizeToken(cat.name)] = cat
        }
        var ids = Set<String>()
        if let cid = image.categoryId?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty { ids.insert(cid) }
        if let pcid = image.parentCategoryId?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty { ids.insert(pcid) }
        if let mapped = byName[normalizeToken(image.category)]?.id { ids.insert(mapped) }
        if let sub = image.subCategory?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty,
           let mapped = byName[normalizeToken(sub)]?.id { ids.insert(mapped) }
        if let subSub = image.subSubCategory?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty,
           let mapped = byName[normalizeToken(subSub)]?.id { ids.insert(mapped) }
        return ids
    }

    private static func sortWallpaperCategoriesHierarchically(_ categories: [WallpaperCategory]) -> [WallpaperCategory] {
        let byId = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        var childrenByParent: [String: [WallpaperCategory]] = [:]
        for cat in categories {
            if let pid = cat.parentId, !pid.isEmpty {
                childrenByParent[pid, default: []].append(cat)
            }
        }
        let roots = categories.filter { ($0.parentId?.isEmpty ?? true) || byId[$0.parentId ?? ""] == nil }
        let comparator: (WallpaperCategory, WallpaperCategory) -> Bool = { a, b in
            if a.sortOrder != b.sortOrder { return a.sortOrder < b.sortOrder }
            return a.name.lowercased() < b.name.lowercased()
        }

        var visited = Set<String>()
        var sorted: [WallpaperCategory] = []

        func visit(_ cat: WallpaperCategory) {
            guard visited.insert(cat.id).inserted else { return }
            sorted.append(cat)
            for child in (childrenByParent[cat.id] ?? []).sorted(by: comparator) {
                visit(child)
            }
        }

        for root in roots.sorted(by: comparator) {
            visit(root)
        }
        for remaining in categories.filter({ !visited.contains($0.id) }).sorted(by: comparator) {
            visit(remaining)
        }
        return sorted
    }

    private static func generatedCategoryId(_ name: String) -> String {
        let slug = name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return "category:\(slug.isEmpty ? "uncategorized" : slug)"
    }

    private static func normalizeToken(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func minNonZero(_ first: Int, _ second: Int) -> Int {
        if first == 0 { return second }
        if second == 0 { return first }
        return min(first, second)
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
