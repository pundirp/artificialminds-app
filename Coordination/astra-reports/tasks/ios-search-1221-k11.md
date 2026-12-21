# QA-051 mixed canonical source forms

Branch astra/ios-search-1221-k11 based on astra/ios-search-1221-k9 7de484aa7e5eb93a09d8bd1023bda78b0f4825b4.

In a decoded catalog containing “Jürgen begins.” and the decomposed spelling in “Jürgen stays.”, either input form lost the second result. K9 could recover only an outright miss. Mixed text within a single phrase could miss both representations.

K11 builds one canonically composed token stream for matching and vocabulary. It keeps the original title, source line, fragment, and chapter values. The app maps normalized UTF-16 highlight offsets back to original scalar positions for decomposed text. No additional search or result merging is needed. The direct SearchEngine search API now also composes input.

Two added regressions cover mixed pages, both forms within one line, a mixed quoted and unquoted phrase, café adjacent to emoji, links and scalar offsets. Isolated Swift XCTest replay produced 12 failed assertions on K9 and none across seven cases here. The bundled C7 harness with both versions produced byte-identical snapshots of all 446 full query results (11,794,069 bytes per snapshot), and all 102 title checks passed. No runner or simulator. Independent review, app build and device verification pending.

Commit f17d324da9df4a3fc57ce02bad6b3cb71c9b6655
