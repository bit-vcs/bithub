///|
fn render_pulls_page(api : @core.ApiState) -> String {
  let prs = api.list_pull_requests()
  let rows : Array[@luna.Node[Unit, String]] = []
  for pr in prs {
    let state_icon = match pr.state {
      "open" => "🟢"
      "merged" => "🟣"
      _ => "⚫"
    }
    rows.push(
      @luna.h("tr", [], [
        @luna.h("td", [], [
          @components.link("/pulls/" + pr.id, [@luna.text("#" + pr.id)]),
        ]),
        @luna.h("td", [], [@luna.text(pr.title)]),
        @luna.h("td", [], [@luna.text(state_icon + " " + pr.state)]),
        @luna.h("td", [], [@luna.text(pr.base_ref + " ← " + pr.head_ref)]),
        @luna.h("td", [], [@luna.text(pr.author)]),
      ]),
    )
  }
  if rows.length() == 0 {
    rows.push(
      @luna.h("tr", [], [
        @luna.h("td", [("colspan", @luna.attr_static("5"))], [
          @luna.text("No pull requests"),
        ]),
      ]),
    )
  }
  let table = @luna.h("table", [("class", @luna.attr_static("wf-table"))], [
    @luna.h("thead", [], [
      @luna.h("tr", [], [
        @luna.h("th", [], [@luna.text("ID")]),
        @luna.h("th", [], [@luna.text("Title")]),
        @luna.h("th", [], [@luna.text("State")]),
        @luna.h("th", [], [@luna.text("Refs")]),
        @luna.h("th", [], [@luna.text("Author")]),
      ]),
    ]),
    @luna.h("tbody", [], rows),
  ])
  render_layout("Pull Requests", [
    @luna.h("h1", [], [@luna.text("Pull Requests")]),
    table,
  ])
}

///|
fn render_pull_detail_page(api : @core.ApiState, id : String) -> PageHtml {
  match api.get_pull_request(id) {
    Some(detail) => {
      let content : Array[@luna.Node[Unit, String]] = [
        @luna.h("h1", [], [@luna.text("PR #" + id + " " + detail.pr.title)]),
        @luna.h("p", [], [
          @luna.text(
            "state: " +
            detail.pr.state +
            " | author: " +
            detail.pr.author +
            " | " +
            detail.pr.base_ref +
            " ← " +
            detail.pr.head_ref,
          ),
        ]),
      ]
      if detail.body.length() > 0 {
        content.push(
          @components.region(aria_label="PR description", [
            @luna.raw_html(@markdown.md_to_html(detail.body)),
          ]),
        )
      }
      match detail.compare {
        Some(cmp) => {
          content.push(
            @luna.h("p", [], [
              @luna.text(
                cmp.commits.length().to_string() +
                " commits, " +
                cmp.all_files.length().to_string() +
                " files changed",
              ),
            ]),
          )
          if cmp.all_files.length() > 0 {
            content.push(@luna.h("h2", [], [@luna.text("Files changed")]))
            let file_nodes : Array[@luna.Node[Unit, String]] = []
            for df in cmp.all_files {
              file_nodes.push(
                @luna.h("li", [], [
                  @luna.h("strong", [], [@luna.text(df.path)]),
                  @luna.text(" [" + df.kind + "]"),
                ]),
              )
            }
            content.push(@luna.h("ul", [], file_nodes))
          }
        }
        None => ()
      }
      // PR comments
      let comments = api.list_pr_comments(id)
      if comments.length() > 0 {
        content.push(
          @luna.h("h2", [], [
            @luna.text("Comments (" + comments.length().to_string() + ")"),
          ]),
        )
        for comment in comments {
          content.push(
            @luna.h(
              "div",
              [
                (
                  "style",
                  @luna.attr_static(
                    "border:1px solid var(--border);border-radius:6px;padding:12px;margin:8px 0;",
                  ),
                ),
              ],
              [
                @luna.h("p", [], [
                  @luna.h("strong", [], [@luna.text(comment.author)]),
                  @luna.text(" · " + format_timestamp(comment.created_at)),
                ]),
                @luna.raw_html(@markdown.md_to_html(comment.body)),
              ],
            ),
          )
        }
      }
      { status: 200, html: render_layout("PR #" + id, content), }
    }
    None =>
      {
        status: 404,
        html: render_layout("Pull Request", [
          @luna.h("h1", [], [@luna.text("PR #" + id)]),
          @luna.h("p", [], [@luna.text("pull request not found")]),
        ]),
      }
  }
}
