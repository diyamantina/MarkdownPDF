import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options.Words {
    /// The Croatian words. Those drawn on the page have only letters that the base fonts hold.
    static let croatian: Self = {
        var words = Self()
        words.tableOfContents = "Sadržaj"
        words.index = "Kazalo"
        words.footnotes = "Bilješke"
        words.pageOfTotal = "Stranica {page} od {total}"
        words.done = "gotovo"
        words.notDone = "nije gotovo"
        words.image = "Slika"
        words.remoteImage = "Slika s weba"
        words.cover = "Naslovnica"
        words.coverOfTitle = "Naslovnica: {title}"
        words.coverByAuthor = "Naslovnica: {author}"
        words.coverOfTitleByAuthor = "Naslovnica: {title}, {author}"
        words.diagram = "Dijagram"
        words.pieChart = "Kružni grafikon"
        words.doughnutChart = "Prstenasti grafikon"
        words.barChart = "Stupčasti grafikon"
        words.lineChart = "Linijski grafikon"
        words.scatterChart = "Raspršeni grafikon"
        words.flow = "Tijek"
        words.flowArrow = "{from} → {to}"
        words.progress = "Napredak"
        words.progressCount = "{value} od {max} ({percent} %)"
        words.note = "Napomena"
        words.colophon = "Kolofon"
        words.colophonTitleByAuthor = "{title}, {author}."
        words.colophonTitle = "{title}."
        words.colophonByAuthor = "{author}."
        words.colophonText = "Ovo je izdanje složeno programom MarkdownPDF, koji iz Markdowna stvara PDF i napisan je samo u Swiftu "
            + "(autorstvo: Mihaela Mihaljevic). MarkdownPDF sam obavlja sve, od Markdowna preko prijeloma stranica do bajtova PDF-a, "
            + "bez preglednika, bez programa za obradu teksta i bez LaTeX-a."
        words.colophonSource = "MarkdownPDF je otvorenog koda: {address}"
        return words
    }()
}
