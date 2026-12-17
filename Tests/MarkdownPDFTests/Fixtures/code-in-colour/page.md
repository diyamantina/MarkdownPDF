# Source code in colour

The same code before and after. Keywords are also heavier and comments slanted, so a page printed in grey can still be read.

## Swift, before

```
func validate(_ document: Document) throws {
    var errors: [String] = []
    if document.servers.isEmpty {
        errors.append("document has no servers")
    }
    for (path, item) in document.paths {
        for (method, operation) in item.operations {
            if operation.responses.isEmpty {
                errors.append("\(method) \(path) has no responses")
            }
            for variable in operation.server?.urlTemplate.variables ?? [] {
                if !operation.server!.variables.keys.contains(variable) {
                    errors.append("\(path) uses undefined variable \(variable)")
                }
            }
        }
    }
    // ... three hundred more lines ...
    if !errors.isEmpty { throw ValidationError(errors) }
}
```

## Swift, after

```swift
func validate(_ document: Document) throws {
    var errors: [String] = []
    if document.servers.isEmpty {
        errors.append("document has no servers")
    }
    for (path, item) in document.paths {
        for (method, operation) in item.operations {
            if operation.responses.isEmpty {
                errors.append("\(method) \(path) has no responses")
            }
            for variable in operation.server?.urlTemplate.variables ?? [] {
                if !operation.server!.variables.keys.contains(variable) {
                    errors.append("\(path) uses undefined variable \(variable)")
                }
            }
        }
    }
    // ... three hundred more lines ...
    if !errors.isEmpty { throw ValidationError(errors) }
}
```

## More Swift, after

```swift
private actor TokenStorage {
    var token: String?

    func getToken() -> String? {
        token
    }

    func setToken(_ newToken: String?) {
        token = newToken
    }
}
```

```swift
import OpenAPIRuntime
import BearerTokenAuthMiddleware

let authMiddleware = BearerTokenAuthenticationMiddleware(
    initialToken: "my-secret-token"
)

let client = Client(
    serverURL: URL(string: "https://api.example.com")!,
    transport: AsyncHTTPClientTransport(),
    middlewares: [authMiddleware]
)
```

## The other languages

### Shell

```bash
# Git exports these to a hook; SwiftPM's own git calls must not see them.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

export TMPDIR="${TMPDIR:-$ROOT/.build/tmp}"
mkdir -p "$TMPDIR"
if [ "$GITHUB_EVENT_NAME" = "pull_request" ]; then
  git fetch --depth=1 origin "refs/pull/$PR_NUMBER/merge"
fi
```

### A session in the terminal

```console
$ git log --oneline -2
4fad07e test(text): run a sample of the conformance files with every test run
947cc91 style(scripts): blank lines the formatter asks for
$ swift build --configuration release
```

### JSON

```json
{
  "mcpServers": {
    "documentation": {
      "command": "/opt/homebrew/bin/documentation",
      "args": ["serve"],
      "timeout": 30,
      "disabled": false
    }
  }
}
```

### YAML

```yaml
name: Linux
on:
  push:
    branches: [main]
jobs:
  build:
    # Self-hosted runner: Codeberg provides no hosted Actions runners.
    runs-on: ubuntu-latest
    container: swift:6.1
    timeout-minutes: 45
    steps:
      - name: Build and test
        run: |
          (cd Packages && swift build)
          bash scripts/test-suites.sh all
```

### HTML and XML

```html
<!-- The page that says it is not there -->
<h1>Apple Developer Documentation</h1>
<a href="#app-main">Skip Navigation</a>
<input placeholder="Search developer.apple.com" disabled>
```

```xml
<key>CADisableMinimumFrameDurationOnPhone</key>
<true/>
```

### CSS

```css
/* Use a near-black and lift the elevated surfaces. */
[data-theme="dark"] {
  --td-bg: #0b0d12;
  --td-surface: rgba(28, 31, 40, 0.86);
}
@media (prefers-color-scheme: dark) {
  .td-embed-frame {
    background: var(--td-surface);
    border: 1px solid var(--td-border);
  }
}
```

### SQL

```sql
SELECT LOWER(uri), COUNT(*)
  FROM docs_metadata
  GROUP BY LOWER(uri)
  HAVING COUNT(*) > 1;
-- (returned empty across 405,782 rows)
```

### Markdown

```markdown
# Source Code

TileDown highlights *fenced* source code, see [the guide](https://tiledown.com).

- a list with `code`
```

### C, C++ and Objective-C

```c
#include <stdio.h>

int main(void) {
    printf("hello\n"); /* the first program */
    return 0;
}
```

```cpp
template <typename T>
auto count_items(const std::vector<T>& values) -> int {
    return static_cast<int>(values.size()); // never negative
}
```

```objc
@interface CubeView : NSView
@property (nonatomic, strong) CALayer *face;
@end

NSString *title = @"Cube"; // the name in the window
[self.face setOpacity:0.5];
```

### TypeScript

```tsx
export const Card = ({ title }: { title: string }) => {
    // A card with one line.
    return <h2 className="card">{`Card: ${title}`}</h2>;
};
```

### A difference

```diff
--- a/Options.swift
+++ b/Options.swift
@@ -144 +144 @@
-codeSyntaxHighlighting: CodeSyntaxHighlighting = .disabled,
+codeSyntaxHighlighting: CodeSyntaxHighlighting = .enabled,
```

### A language that is not named stays plain

```
let nothing = "is guessed" // here
```
