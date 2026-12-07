import Foundation
import LyricsCore
import Testing

struct SynchronizedTextTimingTests {
    @Test func timingRoundTripsThroughLyricsDescription() throws {
        let timing = LyricsLine.Attachments.SynchronizedTextTiming(
            words: [
                .init(
                    characterRange: 0 ..< 5,
                    timeRange: 0.125 ..< 1.625,
                    syllables: [
                        .init(characterRange: 0 ..< 2, timeRange: 0.125 ..< 0.625),
                        .init(characterRange: 2 ..< 5, timeRange: 0.625 ..< 1.625),
                    ]
                ),
            ],
            duration: 2
        )
        var attachments = LyricsLine.Attachments()
        attachments.synchronizedTextTiming = timing
        let lyrics = Lyrics(
            lines: [LyricsLine(content: "Hello", position: 12, attachments: attachments)],
            idTags: [:]
        )

        let serializedLyrics = lyrics.description
        #expect(serializedLyrics.contains("[synchronized-timing]2:"))

        let reparsedLyrics = try #require(Lyrics(serializedLyrics))
        #expect(reparsedLyrics.lines[0].attachments.synchronizedTextTiming == timing)
        #expect(reparsedLyrics.metadata.attachmentTags.contains(.synchronizedTextTiming))
    }

    @Test func versionOnePayloadStillDecodes() throws {
        // Saved `.lrcx` files carry the version-1 JSON payload; the compact
        // encoding must not strand them.
        let versionOnePayload = """
        {"durationMilliseconds":2000,"words":[{"endingCharacterIndex":5,"endingTimeMilliseconds":1625,"startingCharacterIndex":0,"startingTimeMilliseconds":125,"syllables":[{"endingCharacterIndex":2,"endingTimeMilliseconds":625,"startingCharacterIndex":0,"startingTimeMilliseconds":125},{"endingCharacterIndex":5,"endingTimeMilliseconds":1625,"startingCharacterIndex":2,"startingTimeMilliseconds":625}]}]}
        """
        let encodedPayload = Data(versionOnePayload.utf8).base64EncodedString()
        let serializedLyrics = """
        [00:12.000]Hello
        [00:12.000][synchronized-timing]1:\(encodedPayload)
        """

        let lyrics = try #require(Lyrics(serializedLyrics))
        let timing = try #require(lyrics.lines[0].attachments.synchronizedTextTiming)
        #expect(timing.duration == 2)
        #expect(timing.words.count == 1)
        #expect(timing.words[0].characterRange == 0 ..< 5)
        #expect(timing.words[0].timeRange == 0.125 ..< 1.625)
        #expect(timing.words[0].syllables.count == 2)
    }

    @Test func compactPayloadStaysFarBelowTheJSONSize() throws {
        typealias Word = LyricsLine.Attachments.SynchronizedTextTiming.Word
        typealias Syllable = LyricsLine.Attachments.SynchronizedTextTiming.Syllable
        var words: [Word] = []
        for index in 0 ..< 7 {
            let start = index * 4
            let time = TimeInterval(index)
            let firstSyllable = Syllable(characterRange: start ..< (start + 2), timeRange: time ..< (time + 0.4))
            let secondSyllable = Syllable(characterRange: (start + 2) ..< (start + 4), timeRange: (time + 0.4) ..< (time + 0.8))
            words.append(
                Word(
                    characterRange: start ..< (start + 4),
                    timeRange: time ..< (time + 0.8),
                    syllables: [firstSyllable, secondSyllable]
                )
            )
        }
        let timing = LyricsLine.Attachments.SynchronizedTextTiming(words: words, duration: 7)

        let payload = timing.description
        #expect(payload.hasPrefix("2:"))
        // The version-1 form ran to ~2 KB for a line this size; anything near
        // that would mean the compact encoding silently fell back to JSON.
        #expect(payload.count < 400)
    }

    @Test func malformedPayloadIsIgnoredWithoutAffectingTheLyricLine() throws {
        let serializedLyrics = """
        [00:12.000]Hello
        [00:12.000][synchronized-timing]1:not-base-64
        """

        let lyrics = try #require(Lyrics(serializedLyrics))
        #expect(lyrics.lines.count == 1)
        #expect(lyrics.lines[0].content == "Hello")
        #expect(lyrics.lines[0].attachments.synchronizedTextTiming == nil)
    }

    @Test func characterRangeBeyondTheLineIsDiscardedAfterLoading() throws {
        let invalidTiming = LyricsLine.Attachments.SynchronizedTextTiming(
            words: [
                .init(characterRange: 0 ..< 8, timeRange: 0 ..< 1),
            ],
            duration: 1
        )
        let serializedLyrics = """
        [00:12.000]Hello
        [00:12.000][synchronized-timing]\(invalidTiming)
        """

        let lyrics = try #require(Lyrics(serializedLyrics))
        #expect(lyrics.lines[0].attachments.synchronizedTextTiming == nil)
        #expect(!lyrics.metadata.attachmentTags.contains(.synchronizedTextTiming))
    }

    @Test func unknownPayloadVersionFallsBackToLegacyTiming() throws {
        let serializedLyrics = """
        [00:12.000]Hello
        [00:12.000][tt]<0,0><1000>
        [00:12.000][synchronized-timing]99:e30=
        """

        let lyrics = try #require(Lyrics(serializedLyrics))
        #expect(lyrics.lines[0].attachments.synchronizedTextTiming == nil)
        #expect(lyrics.lines[0].attachments.timetag?.tags.first?.index == 0)
        #expect(lyrics.lines[0].attachments.timetag?.duration == 1)
    }

    @Test func legacyInlineTimingDoesNotInventStructuredTiming() throws {
        let serializedLyrics = """
        [00:12.000]Hello
        [00:12.000][tt]<0,0><500,2><1000>
        """

        let lyrics = try #require(Lyrics(serializedLyrics))
        #expect(lyrics.lines[0].attachments.synchronizedTextTiming == nil)
        #expect(lyrics.lines[0].attachments.timetag?.tags.count == 2)
    }

    @Test func reversedSerializedRangesAreRejectedWithoutConstructingAnInvalidRange() throws {
        let malformedPayload = """
        {"durationMilliseconds":1000,"words":[{"endingCharacterIndex":1,"endingTimeMilliseconds":1000,"startingCharacterIndex":5,"startingTimeMilliseconds":0,"syllables":[]}]}
        """
        let encodedPayload = Data(malformedPayload.utf8).base64EncodedString()
        let serializedLyrics = """
        [00:12.000]Hello
        [00:12.000][tt]<0,0><1000>
        [00:12.000][synchronized-timing]1:\(encodedPayload)
        """

        let lyrics = try #require(Lyrics(serializedLyrics))
        #expect(lyrics.lines[0].attachments.synchronizedTextTiming == nil)
        #expect(lyrics.lines[0].attachments.timetag != nil)
    }
}
