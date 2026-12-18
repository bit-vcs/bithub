///|
test "sanitize_rel_path blocks traversal" {
  @debug.debug_inspect(
    @bithub.sanitize_rel_path("README.md"),
    content=(
      #|Some("README.md")
    ),
  )
  @debug.debug_inspect(
    @bithub.sanitize_rel_path("/src/main.mbt"),
    content=(
      #|Some("src/main.mbt")
    ),
  )
  @debug.debug_inspect(@bithub.sanitize_rel_path("../secret"), content="None")
  @debug.debug_inspect(@bithub.sanitize_rel_path("a/../../b"), content="None")
}

///|
test "extract_blob_path strips route prefix" {
  inspect(@bithub.extract_blob_path("/blob/README.md"), content="README.md")
  inspect(
    @bithub.extract_blob_path("/blob/src/core/core.mbt"),
    content="src/core/core.mbt",
  )
  inspect(@bithub.extract_blob_path("/"), content="")
}

///|
test "as_view_html falls back to markdown renderer for unknown extensions" {
  let html = @bithub.as_view_html("src/main.unknown", "fn main {}")
  assert_true(html.contains("<pre"))
  assert_true(html.contains("fn main"))
}

///|
test "as_view_html highlights known code files with syntree" {
  let html = @bithub.as_view_html("src/main.ts", "const x = 1")
  assert_true(html.contains("class=\"highlight"))
  assert_true(html.contains("color: #"))
}

///|
test "render_layout contains issues link" {
  let state = @bithub.RepoState::new(".")
  let html = state.render_layout("README.md", "<p>ok</p>")
  assert_true(html.contains("href=\"/issues\""))
}

///|
test "render_layout supports route_base for catalog repo pages" {
  let state = @bithub.RepoState::new(".", route_base="/repo/repo-1")
  let html = state.render_layout("README.md", "<p>ok</p>")
  assert_true(html.contains("href=\"/repo/repo-1/issues\""))
  assert_true(html.contains("/repo/repo-1"))
}

///|
test "render_layout uses split layout container" {
  let state = @bithub.RepoState::new(".")
  let html = state.render_layout("README.md", "<p>ok</p>")
  assert_true(html.contains("class=\"split-layout\""))
  assert_true(html.contains("class=\"split-resizer\""))
  assert_true(html.contains("role=\"separator\""))
}

///|
test "render_layout includes dark mode css" {
  let state = @bithub.RepoState::new(".")
  let html = state.render_layout("README.md", "<p>ok</p>")
  assert_true(html.contains("prefers-color-scheme: dark"))
}

///|
test "render_layout uses collapsible tree for filer" {
  let state = @bithub.RepoState::new(".")
  let html = state.render_layout("src/cmd/bithub/main.mbt", "<p>ok</p>")
  assert_true(html.contains("role=\"tree\""))
  assert_true(html.contains("role=\"treeitem\""))
  assert_true(html.contains("nav ul[role=tree]"))
  assert_true(html.contains("class=\"file-tree-icon file-tree-icon-dir\""))
  assert_true(html.contains("class=\"file-tree-icon file-tree-icon-file\""))
  assert_true(html.contains("class=\"file-tree-dir\""))
  assert_true(html.contains("data-tree-path=\"src\""))
  assert_true(html.contains("[*] main.mbt"))
  assert_true(!html.contains("[*] src/cmd/bithub/main.mbt"))
  assert_true(html.contains("<summary"))
}

///|
test "replace_path_prefix_with_tilde shortens home path" {
  assert_true(
    @bithub.replace_path_prefix_with_tilde(
      "/Users/mz/ghq/github.com/bit-vcs/bithub", "/Users/mz",
    ) ==
    "~/ghq/github.com/bit-vcs/bithub",
  )
  assert_true(
    @bithub.replace_path_prefix_with_tilde(
      "/Users/mz/ghq/github.com/bit-vcs/bithub", "/Users/mz/",
    ) ==
    "~/ghq/github.com/bit-vcs/bithub",
  )
  assert_true(
    @bithub.replace_path_prefix_with_tilde("/tmp/workspace", "/Users/mz") ==
    "/tmp/workspace",
  )
}

///|
test "as_issues_html renders issue summaries" {
  let html = @bithub.as_issues_html([
    @bithub.issue_summary("issue-1", "Bug report", "open"),
  ])
  assert_true(html.contains("<h1>Issues</h1>"))
  assert_true(html.contains("issue-1"))
  assert_true(html.contains("Bug report"))
  assert_true(html.contains("open"))
}

///|
test "render_issues returns page response" {
  let state = @bithub.RepoState::new(".")
  let page = state.render_issues()
  inspect(page.status, content="200")
  assert_true(page.html.contains("<h1>Issues</h1>"))
}

///|
test "scan_repo_files includes README.md in this repository" {
  let files = @bithub.scan_repo_files(".", 400)
  assert_true(files.contains("README.md"))
}

///|
test "load_repo_issues returns empty for path without .git" {
  let issues = @bithub.load_repo_issues("/__bithub_no_such_repo__", 10)
  inspect(issues.length(), content="0")
}
