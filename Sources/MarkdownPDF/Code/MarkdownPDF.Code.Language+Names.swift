import MarkdownPDFNamespace

extension MarkdownPDF.Code.Language {
    /// The names a language is known by after a fence, the first being its own.
    static let names: [[String]] = [
        ["swift"],
        ["bash", "sh", "shell", "zsh", "ksh", "fish"],
        ["console", "shell-session", "shellsession", "sh-session", "terminal"],
        ["objective-c", "objc", "objectivec", "obj-c", "m", "mm", "objective-c++", "objc++"],
        ["cpp", "c++", "cc", "cxx", "hpp", "h", "hh"],
        ["c"],
        ["metal", "msl", "hlsl", "glsl"],
        ["javascript", "js", "jsx", "mjs", "cjs"],
        ["typescript", "ts", "mts", "cts"],
        ["tsx"],
        ["css", "scss", "less"],
        ["html", "xml", "xhtml", "svg", "plist", "vue"],
        ["json", "jsonc", "json5"],
        ["yaml", "yml"],
        ["toml"],
        ["ini", "cfg", "conf", "properties"],
        ["sql", "sqlite", "postgresql", "mysql"],
        ["markdown", "md", "mdx"],
        ["diff", "patch"],
        ["python", "py", "python3"],
        ["ruby", "rb"],
        ["java"],
        ["kotlin", "kt", "kts"],
        ["csharp", "cs", "c#"],
        ["go", "golang"],
        ["rust", "rs"],
        ["perl", "pl", "pm"],
        ["r"],
        ["makefile", "make", "mk"],
        ["cmake"],
        ["dockerfile", "docker"],
        ["pascal", "delphi", "pp"],
        ["lisp", "scheme", "clojure", "clj", "elisp"],
        ["lua"],
        ["haskell", "hs"],
        ["ada", "adb", "ads"],
        ["erlang", "erl"],
        ["latex", "tex"],
        ["vb", "vbs", "visualbasic", "visual-basic"],
    ]

    private static let byName: [String: Self] = {
        var languages: [String: Self] = [:]
        for names in names {
            let language = make(names[0])
            for name in names {
                languages[name] = language
            }
        }
        return languages
    }()

    /// The language a fence names, or nil when it names none or one that is not known. Nothing is guessed from the code.
    ///
    /// The first word counts: "swift title=A", "{.swift}" and "swift,ignore" are Swift.
    init?(hint: String?) {
        guard let word = hint?.split(whereSeparator: { " \t,{}".contains($0) }).first, let language = Self.byName[word.drop { $0 == "." }.lowercased()] else {
            return nil
        }
        self = language
    }
}
