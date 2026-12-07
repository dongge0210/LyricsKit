import Foundation
import LyricsCore
import Testing
@testable import LyricsService

struct TimedTextMarkupLanguageParserTests {
    @Test func flatSpansPreserveWordStartAndEndTimes() throws {
        let timedTextMarkupLanguageContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <tt xmlns="http://www.w3.org/ns/ttml" xml:lang="zh-Hant">
          <body><div><p begin="29.188" end="32.398"><span begin="29.188" end="30.449">故事的</span><span begin="30.449" end="32.398">小黃花</span></p></div></body>
        </tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))
        let line = try #require(lyrics.lines.first)
        let timing = try #require(line.attachments.synchronizedTextTiming)

        #expect(line.content == "故事的小黃花")
        #expect(abs((timing.duration ?? 0) - 3.21) < 0.000_001)
        #expect(timing.words.count == 2)
        #expect(timing.words[0].characterRange == 0 ..< 3)
        #expect(abs(timing.words[0].timeRange.lowerBound - 0) < 0.000_001)
        #expect(abs(timing.words[0].timeRange.upperBound - 1.261) < 0.000_001)
        #expect(timing.words[0].syllables.count == 1)
        #expect(timing.words[0].syllables[0].characterRange == 0 ..< 3)
        #expect(abs(timing.words[0].syllables[0].timeRange.upperBound - 1.261) < 0.000_001)
        #expect(timing.words[1].characterRange == 3 ..< 6)
        #expect(abs(timing.words[1].timeRange.lowerBound - 1.261) < 0.000_001)
        #expect(abs(timing.words[1].timeRange.upperBound - 3.21) < 0.000_001)

        let compatibilityTiming = try #require(line.attachments.timetag)
        #expect(compatibilityTiming.tags.map(\.index) == [0, 3])
        #expect(abs(compatibilityTiming.tags[1].time - 1.261) < 0.000_001)
    }

    @Test func nestedSpansBecomeSyllablesWithinOneWord() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml" xml:lang="en">
          <body><div><p begin="20.000" end="22.000"><span begin="20.000" end="22.000"><span begin="20.000" end="20.500">Hel</span><span begin="20.500" end="22.000">lo</span></span></p></div></body>
        </tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))
        let timing = try #require(lyrics.lines.first?.attachments.synchronizedTextTiming)
        let word = try #require(timing.words.first)

        #expect(timing.words.count == 1)
        #expect(word.characterRange == 0 ..< 5)
        #expect(word.timeRange == 0 ..< 2)
        #expect(word.syllables.count == 2)
        #expect(word.syllables[0].characterRange == 0 ..< 3)
        #expect(word.syllables[0].timeRange == 0 ..< 0.5)
        #expect(word.syllables[1].characterRange == 3 ..< 5)
        #expect(word.syllables[1].timeRange == 0.5 ..< 2)
    }

    @Test func indentationBeforeTheFirstSpanDoesNotShiftCharacterRanges() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml"><body><div>
          <p begin="10.000" end="11.000">
            <span begin="10.000" end="11.000">Hi</span>
          </p>
        </div></body></tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))
        let line = try #require(lyrics.lines.first)
        let timing = try #require(line.attachments.synchronizedTextTiming)

        #expect(line.content == "Hi")
        #expect(timing.words.map(\.characterRange) == [0 ..< 2])
        #expect(line.attachments.timetag?.tags.map(\.index) == [0])
    }

    @Test func characterRangesUseExtendedGraphemeClustersAcrossMixedLanguages() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml" xml:lang="und">
          <body><div><p begin="0.000" end="3.000"><span begin="0.000" end="1.000">👨‍👩‍👧‍👦</span><span begin="1.000" end="2.000">é</span><span begin="2.000" end="3.000">中</span></p></div></body>
        </tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))
        let line = try #require(lyrics.lines.first)
        let timing = try #require(line.attachments.synchronizedTextTiming)

        #expect(line.content.count == 3)
        #expect(timing.words.map(\.characterRange) == [0 ..< 1, 1 ..< 2, 2 ..< 3])
        #expect(line.attachments.timetag?.tags.map(\.index) == [0, 1, 2])
    }

    @Test func spansWithoutExplicitEndsKeepTheLegacyInlineStarts() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml" xml:lang="en">
          <body><div><p begin="10.000" end="12.000"><span begin="10.000">Hi</span><span begin="11.000">there</span></p></div></body>
        </tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))
        let line = try #require(lyrics.lines.first)
        #expect(line.attachments.synchronizedTextTiming == nil)
        #expect(line.attachments.timetag?.tags.map(\.index) == [0, 2])
        #expect(line.attachments.timetag?.tags.map(\.time) == [0, 1])
    }

    @Test func lineTimingSupportsHourPrefixedTimestamps() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml"
            xmlns:itunes="http://music.apple.com/lyric-ttml-internal"
            xml:lang="en" itunes:timing="Line">
          <head><metadata><iTunesMetadata><translations/></iTunesMetadata></metadata></head>
          <body dur="00:02:04.780"><div begin="00:00:05.720" end="00:02:04.780">
            <p begin="00:00:05.720" end="00:00:08.410">First line</p>
            <p begin="00:02:02.120" end="00:02:04.780">Last line</p>
          </div></body>
        </tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))

        #expect(lyrics.lines.map(\.position) == [5.720, 122.120])
        #expect(lyrics.lines.map(\.content) == ["First line", "Last line"])
        #expect(lyrics.lines.contains { $0.position != 0 || $0.attachments.timetag != nil })
    }

    @Test func backgroundVocalSpansKeepTheirRoleAndRange() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml"
            xmlns:ttml="http://www.w3.org/ns/ttml#metadata"
            xml:lang="zh-Hant">
          <body><div><p begin="10.000" end="14.000"><span begin="10.000" end="11.000">今晚</span><span begin="11.000" end="14.000" ttml:role="x-bg">(和聲)</span></p></div></body>
        </tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))
        let line = try #require(lyrics.lines.first)

        #expect(line.content == "今晚(和聲)")
        let roles = try #require(line.attachments.ttmlRoles)
        #expect(roles.attributes.count == 1)
        #expect(roles.attributes[0].content == "x-bg")
        #expect(roles.attributes[0].range == 2 ..< 6)
        // Role bookkeeping must not disturb the word timings.
        #expect(line.attachments.synchronizedTextTiming?.words.count == 2)
    }

    /// Real Apple Music payloads use the `ttm` prefix — and nest the background
    /// spans inside the line, so the role wrapper itself carries no timing.
    @Test func appleMusicTtmPrefixedRoleIsRecognized() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml"
            xmlns:ttm="http://www.w3.org/ns/ttml#metadata"
            xmlns:itunes="http://music.apple.com/lyric-ttml-internal"
            itunes:timing="Word" xml:lang="en">
          <body><div begin="2:19.824" end="2:22.740"><p begin="2:19.824" end="2:22.740" itunes:key="L45" ttm:agent="v2"><span begin="2:19.824" end="2:20.191">So</span> <span begin="2:20.191" end="2:20.503">tough,</span> <span begin="2:20.503" end="2:20.767">it's</span> <span begin="2:20.767" end="2:20.956">a</span> <span begin="2:20.956" end="2:21.221">cold</span> <span begin="2:21.221" end="2:21.512">world</span> <span ttm:role="x-bg"><span begin="2:20.504" end="2:22.062">(Whoa,</span> <span begin="2:22.062" end="2:22.740">yeah)</span></span></p></div></body>
        </tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))
        let line = try #require(lyrics.lines.first)

        #expect(line.content == "So tough, it's a cold world (Whoa, yeah)")
        let roles = try #require(line.attachments.ttmlRoles)
        #expect(roles.attributes.count == 1)
        #expect(roles.attributes[0].content == "x-bg")
        #expect(roles.attributes[0].range == 28 ..< 40)
        #expect(line.attachments.synchronizedTextTiming?.words.count == 7)
        // The line is attributed to the second voice.
        #expect(line.attachments[.ttmlAgent] == "v2")
    }

    @Test func roleAttachmentSurvivesDescriptionRoundTrip() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml"
            xmlns:ttm="http://www.w3.org/ns/ttml#metadata"
            xmlns:itunes="http://music.apple.com/lyric-ttml-internal"
            itunes:timing="Word" xml:lang="en">
          <body><div begin="2:19.824" end="2:22.740"><p begin="2:19.824" end="2:22.740" itunes:key="L45" ttm:agent="v2"><span begin="2:19.824" end="2:20.191">So</span> <span begin="2:20.191" end="2:20.503">tough,</span> <span begin="2:20.503" end="2:20.767">it's</span> <span begin="2:20.767" end="2:20.956">a</span> <span begin="2:20.956" end="2:21.221">cold</span> <span begin="2:21.221" end="2:21.512">world</span> <span ttm:role="x-bg"><span begin="2:20.504" end="2:22.062">(Whoa,</span> <span begin="2:22.062" end="2:22.740">yeah)</span></span></p></div></body>
        </tt>
        """

        let parsed = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))
        // LyricsX persists lyrics as its `.lrcx` description, so the role has
        // to survive a write and read of that text, not just the TTML parse.
        let reloaded = try #require(Lyrics(parsed.description))
        let roles = try #require(reloaded.lines.first?.attachments.ttmlRoles)

        #expect(roles.attributes.count == 1)
        #expect(roles.attributes[0].content == "x-bg")
        #expect(roles.attributes[0].range == 28 ..< 40)
    }

    @Test func linesWithoutRolesCarryNoRoleAttachment() throws {
        let timedTextMarkupLanguageContent = """
        <tt xmlns="http://www.w3.org/ns/ttml" xml:lang="en">
          <body><div><p begin="1.000" end="2.000"><span begin="1.000" end="2.000">plain</span></p></div></body>
        </tt>
        """

        let lyrics = try #require(Lyrics(ttmlContent: timedTextMarkupLanguageContent))

        #expect(lyrics.lines.first?.attachments.ttmlRoles == nil)
    }
}
