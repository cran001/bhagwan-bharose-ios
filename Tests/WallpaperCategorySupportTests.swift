import XCTest
@testable import BhagwanBharose

final class WallpaperCategorySupportTests: XCTestCase {
    func testBuildAndMatchHierarchicalCategories() {
        let image = ImageResourceData(
            id: "img1",
            title: "Radha Raman",
            description: nil,
            category: "Radha Raman",
            tags: [],
            imageUrl: "https://example.com/1.jpg",
            thumbnailUrl: nil,
            smallUrl: nil,
            mediumUrl: nil,
            largeUrl: nil,
            sourceName: nil,
            sourceUrl: nil,
            isFavorite: false,
            dateAddedMillis: 0,
            lastViewedMillis: nil,
            localPath: nil,
            subCategory: "Vrindavan",
            subSubCategory: nil,
            visibleDate: nil,
            expiresOn: nil,
            isSponsorAd: false,
            isPremium: false,
            authorId: nil,
            categoryId: "cat_radha_raman",
            parentCategoryId: "cat_vrindavan"
        )

        let categories = WallpaperCategorySupport.buildWallpaperCategories(from: [image])
        XCTAssertEqual(categories.count, 2)
        XCTAssertTrue(WallpaperCategorySupport.matchesSelectedWallpaperCategory(
            image: image,
            selectedCategories: ["cat_vrindavan"],
            categories: categories
        ))
        XCTAssertTrue(WallpaperCategorySupport.matchesSelectedWallpaperCategory(
            image: image,
            selectedCategories: ["cat_radha_raman"],
            categories: categories
        ))
    }

    func testSponsorAdNeverMatches() {
        let sponsor = ImageResourceData(
            id: "ad1",
            title: "Sponsor",
            description: nil,
            category: "Ads",
            tags: [],
            imageUrl: "https://example.com/ad.jpg",
            thumbnailUrl: nil,
            smallUrl: nil,
            mediumUrl: nil,
            largeUrl: nil,
            sourceName: nil,
            sourceUrl: nil,
            isFavorite: false,
            dateAddedMillis: 0,
            lastViewedMillis: nil,
            localPath: nil,
            subCategory: nil,
            subSubCategory: nil,
            visibleDate: nil,
            expiresOn: nil,
            isSponsorAd: true,
            isPremium: false,
            authorId: nil,
            categoryId: nil,
            parentCategoryId: nil
        )
        XCTAssertFalse(WallpaperCategorySupport.matchesSelectedWallpaperCategory(image: sponsor, selectedCategories: []))
    }
}
