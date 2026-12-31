import assert from "node:assert/strict";
import test from "node:test";
import { renderMarkdown } from "../src/lib/markdown.ts";

test("a single Enter keeps the next line's two full-width spaces", () => {
  const lines = ["　　第一行。", "　　第二行。", "　　第三行。"];
  for (const separator of ["\n", "\r\n", "  \n"]) {
    assert.equal(renderMarkdown(lines.join(separator)).trim(), `<p>${lines.join("<br>")}</p>`);
  }
});

test("blank lines still separate paragraphs and code keeps literal newlines", () => {
  assert.equal(renderMarkdown("甲\n\n乙").trim(), "<p>甲</p>\n<p>乙</p>");
  assert.equal(renderMarkdown("~~~\nfirst\nsecond\n~~~").trim(), "<pre><code>first\nsecond\n</code></pre>");
});
