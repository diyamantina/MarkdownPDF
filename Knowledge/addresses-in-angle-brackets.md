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
