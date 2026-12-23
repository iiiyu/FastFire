import Foundation
import Testing
@testable import FastFireCore

struct AppRecordTests {
    @Test(arguments: [
        ("微信", "wei xin"),
        ("QQ音乐", "QQ yin yue"),
        ("网易云音乐", "wang yi yun yin yue"),
        ("招商银行", "zhao shang yin hang"),
        ("重庆", "chong qing"),
        ("旅行", "lv xing"),
    ])
    func transliteratesChinese(name: String, pinyin: String) {
        #expect(Pinyin.syllables(of: name) == pinyin)
    }

    @Test(arguments: ["Safari", "", "カメラ"])
    func leavesOtherNamesAlone(name: String) {
        #expect(Pinyin.syllables(of: name) == nil)
    }

    @Test(arguments: ["微信", "weixin", "wx", "wei xin", "WeiX", "xin", "wechat", "chat"])
    func findsChineseApp(query: String) {
        #expect(AppRecord.stub("微信", aliases: ["WeChat"]).score(for: SearchText(query)) != nil)
    }

    @Test func findsAppByPinyinOfAlias() {
        #expect(AppRecord.stub("WeChat", aliases: ["微信"]).score(for: SearchText("wx")) != nil)
    }

    @Test(arguments: ["eixi", "wixn"])
    func matchesPinyinOnlyAtSyllables(query: String) {
        #expect(AppRecord.stub("微信").score(for: SearchText(query)) == nil)
    }

    @Test func prefersNameOverAlias() throws {
        let query = SearchText("code")
        let named = try #require(AppRecord.stub("Code").score(for: query))
        let aliased = try #require(AppRecord.stub("Visual Studio Code", aliases: ["Code"]).score(for: query))
        let prefixed = try #require(AppRecord.stub("Codex").score(for: query))
        #expect(named > aliased)
        #expect(aliased > prefixed)
    }
}
