# An address in angle brackets is a link only when a reader can go there

CommonMark reads `<` a word of two or more letters, a colon, anything without a blank, `>` as a link (section 6.5). So `<doc:Article>`, `<std::vector>`
and `<Key:Value>` are links by the specification, and a web page drops their brackets.

This library differs on purpose. Such a word is a link when it holds `://`, is a mail address, or has one of the schemes `mailto`, `tel`, `sms`,
`facetime`, `xmpp`, `geo` and `magnet`. Anything else is drawn as it is written, with its brackets. On paper and in a reader of PDF files a link with a
scheme nobody knows leads nowhere, and `std::vector` without its brackets is another text.

A link with words of its own, `[Open](my-app:1)`, stays a link: its writer asked for it. What would run something (`javascript:`, `vbscript:`, `data:`) is
never a link, in whatever form it is written.

MEASURED on 12515 documents: 122 hold `<doc:Name>`, one `<SE-0114:...>` and one `<function:filename>`; none holds a link whose words are the address of
such a scheme, `[a:b](a:b)`, which the layout cannot tell from the form in brackets.

CHECKED by `LinkAddressTests`.

## What the change did to 12515 documents

MEASURED by reading every word and its place back from both builds. 191 documents changed. In 85 all words and places are the same and only the file is written
in another way. The changed words of the others, by kind:

| Places | Documents | What changed |
|---:|---:|---|
| 633 | 90 | A character written by name or number is drawn as the character |
| 214 | 9 | The brackets of a name or an address are kept |
| 50 | 16 | The same letters, cut into other words, because a run or a line ends elsewhere |
| 164 | 27 | None of these at first sight, read one by one |

The last 27: in 12 the same words are read in another order, since a table breaks at another row. In 4 a table moves and the head of its columns is repeated on
fewer pages or at other places. In 2 the number signs of a heading without words are no longer printed. In 1 a bold passage with `<0.1` in
it was printed with its stars and accents and is bold now. In 1 the number sign of `C#` is back. In 2 the underlines of `!=(_:_:)` are back. In 5 two
underlines in a comment are lost (`issues/2026-12-17-emphasis-is-read-inside-a-comment-in-a-line.md`). No other letter of a text is lost.

Two documents have the same words at other places: one line 12 points to the right, where a heading begins with a wide blank that is kept now (only spaces and tabs
are cut off), and one by less than a point.
