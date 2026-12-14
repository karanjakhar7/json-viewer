# JSON Viewer

Search keys and values inside collapsed JSON, narrow results by path, and compare two documents side by side. Both versions work offline.

**[Open JSON Viewer](https://karanjakhar7.github.io/json-viewer/)**

- **Browser** — Open the link above, paste JSON or choose a file. Your documents are processed in your browser.
- **Offline** — Download [index.html](docs/index.html) using GitHub’s **Download raw file** button, then open the saved file in a desktop browser.
- **Mac** — Follow the [build instructions](#building-and-testing) to run the same viewer in a Swift AppKit and WebKit host.

## Start here

Paste JSON on the left, drop a UTF-8 file, or choose Open. The source pane is a scratchpad. Prettify changes only the scratchpad. Copy any changes you want to keep before closing a tab, closing the window or quitting. The viewer does not save edits or restore tabs after quitting.

Press Command–Shift–F in the Mac app to find text in the tree from either pane. Command–F searches the focused pane. Press Return or Shift–Return to move through hits and Escape to clear the search. Aa toggles case sensitivity for the search term. In a browser, click Find in tree if the browser takes a shortcut. The magnifier beside Source searches the raw text.

## Filters

Click Filters next to the search field. Enter a term such as `pending` and select Values only to avoid matching field names. For example, set Include to `orders[*].status, state` and Exclude to `debug, orders[0]`. This finds matching order statuses and state fields while skipping the debug subtree and the first order.

| Pattern | Meaning |
| --- | --- |
| `email, status` | Either key at any depth |
| `*Id, user_*` | Any key ending in Id or starting with user_ |
| `orders[*].status` | The status field in each member of the top-level orders array |
| `orders[0].status` | Only the first order's status |
| `$.result.*.name` | One intervening key or array index under result |
| `**.customer.email` | Email under customer at any depth |
| `debug, **.private` | In Exclude, skip these branches and their descendants |
| `$["key.with.dots"]["a,b"]` | Literal keys with special characters |

Keys and path patterns are case-sensitive. A single key matches anywhere. Multi-part paths start at the root unless prefixed with `**`. Use dots or slashes between segments. An asterisk within a key matches any number of characters. A double asterisk as its own segment matches zero or more levels. Include accepts any matching pattern. Leave it blank to search everywhere. Matching a container includes its descendants. Exclude always wins.

Enable Matches only to hide unrelated branches, or leave the search term blank with Matches only enabled to preview a set of fields. Collapsing Filters leaves a summary visible. Click its × to clear the rules. Filtering affects the tree view and search. Copy subtree and Compare still use full data, including hidden fields.

Choose Keys only, Values only or Keys & values. Exact match checks the whole key or scalar. Regex uses JavaScript expressions without surrounding slashes. It runs in a local worker with a two-second timeout and skips zero-length hits. Queries are limited to 1,024 UTF-16 units. Each path box accepts 64 patterns and up to 2,048 UTF-16 units.

## Tree actions, tabs and comparison

- Right-click a row or use its ⋯ menu to copy a path, key, array index, value or complete subtree. Choose Include this path or Exclude this path to add it directly to the filters.
- JSON strings containing objects or arrays expand automatically into searchable branches marked JSON. Use Decode in new tab for a standalone copy, or Copy original string for its original escaped spelling. The source stays unchanged. Decoding stops after four layers or at the document budget.
- Click + or use Command–T to start a new tab. Double-click the active tab name to rename it. Each tab keeps its own search and filters. Command–O opens files as tabs, Command–N starts a window and Command–W closes the current tab or last window.
- Choose Compare to see added, removed and changed fields in two tabs. Use the selectors to pick documents and the arrows to reverse the comparison. Search by path or value, or filter by change type. Back to tree returns to the active document. Object key order and whitespace between tokens are ignored. Duplicate keys pair by occurrence and arrays pair by index. Number spelling is preserved, so 2 and 2.00 count as different.
- Drag the pane divider to resize. Double-click it to reset the split.

## Scope and limits

Each tab accepts a single JSON document. Files are limited to 16 MiB, pasted text to 16,777,216 UTF-16 units, and trees to 300,000 values and 512 nested levels. Very large inputs can take time to render. Large sibling lists use pages and automatic expansion is bounded. Search still covers the indexed tree. In long strings, highlighting is limited to a window of occurrences around the active match. Repeated keys can have identical paths.

Processing happens locally. No data or telemetry is sent by the viewer. The app uses a nonpersistent WebKit session and a read-only entitlement for user-selected documents. WebKit on the development Mac required the network-client entitlement to launch. Navigation is restricted to the bundled page and its content security policy disallows external resource loads. The portable version runs under the recipient's browser settings and extensions.

## Building and testing

Use macOS with current Apple Command Line Tools and Swift 6. The build targets macOS 14 and later for Apple silicon and Intel. The build script produces a locally signed bundle in build/JSON Viewer.app. It does not install anything or change file defaults.

```sh
./build.sh
./test.sh
```

The tests run against a nonpersistent WebKit view at three sizes. With Node.js available, the test script also runs a deterministic set of 5,000 checks against the parser and formatter. The tests use generated examples, never the user's documents.

## Sharing

Share [the hosted viewer](https://karanjakhar7.github.io/json-viewer/) or send the standalone [HTML file](docs/index.html). The link and the file contain only the viewer. Neither includes your open tabs or documents.

GitHub Pages publishes the `docs` directory on `main`. The Mac build bundles the same `docs/index.html` file. Keep personal data and sample documents out of the repository.

For a public Mac release, choose a bundle identifier controlled by the publisher, sign the hardened build with a Developer ID Application certificate, submit it to Apple's notary service, staple the accepted ticket and test a downloaded copy on clean Macs. See [Apple's distribution guide](https://developer.apple.com/macos/distribution). This source package contains no signing credentials.
