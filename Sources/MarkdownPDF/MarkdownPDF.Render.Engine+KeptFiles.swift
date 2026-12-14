import Foundation

extension MarkdownPDF.Render.Engine {
    /// The written file, unchanged.
    ///
    /// A build made with `-Xswiftc -DKEEP_WRITTEN_FILES`, which only `scripts/check-written-files.sh` asks for, also
    /// writes a copy into the directory `MARKDOWNPDF_WRITTEN_FILES` names, so that every file the tests render can be
    /// checked from its bytes. No other build reads the variable or writes anything.
    func kept(_ data: Data) -> Data {
        #if KEEP_WRITTEN_FILES
            if let directory = ProcessInfo.processInfo.environment["MARKDOWNPDF_WRITTEN_FILES"] {
                let file = URL(fileURLWithPath: directory).appendingPathComponent(UUID().uuidString + ".pdf")
                do {
                    try data.write(to: file)
                } catch {
                    preconditionFailure("a written file could not be kept: \(error)")
                }
            }
        #endif
        return data
    }
}
