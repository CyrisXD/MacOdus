import XCTest
@testable import iOdus

final class GameRecipesTests: XCTestCase {
    func testTheRepositoryFileParses() throws {
        let recipes = try XCTUnwrap(GameRecipes.load(GameRecipes.bundledURL))
        XCTAssertGreaterThan(recipes.version, 0)
        XCTAssertEqual(recipes.recipes["9N4PT8HGCDHQ"]?.runtime, GameCompat.d3dmetal4Runtime, "Gears of War: E-Day")
        XCTAssertNotNil(recipes.recipes["9N4PT8HGCDHQ"]?.note)
    }

    func testARecipeCannotSetVariablesThatLoadCode() throws {
        let json = #"{"schema":1,"version":2,"games":[{"ids":["abc"],"environment":{"DYLD_INSERT_LIBRARIES":"/x","WINEPREFIX":"/y","WINEDLLOVERRIDES":"a=n"}}]}"#
        let recipes = try XCTUnwrap(GameRecipes.parse(Data(json.utf8)))
        XCTAssertEqual(recipes.recipes["ABC"]?.environment, ["WINEDLLOVERRIDES": "a=n"])
    }

    func testAFileWithANewerSchemaIsIgnored() {
        XCTAssertNil(GameRecipes.parse(Data(#"{"schema":2,"version":9,"games":[]}"#.utf8)))
        XCTAssertNil(GameRecipes.parse(Data("not json".utf8)))
    }

    func testTheNewestVersionWins() {
        let old = GameRecipes(version: 1), new = GameRecipes(version: 3)
        XCTAssertEqual(GameRecipes.newest([old, nil, new]).version, 3)
        XCTAssertEqual(GameRecipes.newest([nil]).version, 0)
    }

    func testTheRemoteFileIsTheRepositoryFile() {
        XCTAssertEqual(GameRecipes.remoteURL("burghr/iOdus")?.absoluteString,
                       "https://raw.githubusercontent.com/burghr/iOdus/HEAD/compat/games.json")
    }
}
