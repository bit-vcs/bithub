///|
fn render_issues_page(api : @core.ApiState) -> String {
  let issues = api.list_issues()
  let rows : Array[@luna.Node[Unit, String]] = []
  for issue in issues {
    let state_label = if issue.state == "open" { "🟢" } else { "🟣" }
    rows.push(
      @luna.h("tr", [], [
        @luna.h("td", [], [
          @components.link("/issues/" + issue.id, [@luna.text("#" + issue.id)]),
        ]),
        @luna.h("td", [], [@luna.text(issue.title)]),
        @luna.h("td", [], [@luna.text(state_label + " " + issue.state)]),
        @luna.h("td", [], [@luna.text(issue.author)]),
      ]),
    )
  }
  if rows.length() == 0 {
    rows.push(
      @luna.h("tr", [], [
        @luna.h("td", [("colspan", @luna.attr_static("4"))], [
          @luna.text("No issues"),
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
        @luna.h("th", [], [@luna.text("Author")]),
      ]),
    ]),
    @luna.h("tbody", [], rows),
  ])
  render_layout("Issues", [@luna.h("h1", [], [@luna.text("Issues")]), table])
}

///|
fn render_issue_detail_page(api : @core.ApiState, id : String) -> PageHtml {
  match api.get_issue(id) {
    Some(detail) => {
      let state_label = if detail.issue.state == "open" {
        "open"
      } else {
        "closed"
      }
      let content : Array[@luna.Node[Unit, String]] = [
        @luna.h("h1", [], [
          @luna.text("#" + detail.issue.id + " " + detail.issue.title),
        ]),
        @luna.h("p", [], [
          @luna.text(
            "state: " +
            state_label +
            " | author: " +
            detail.issue.author +
            " | created: " +
            format_timestamp(detail.issue.created_at),
          ),
        ]),
      ]
      if detail.issue.body.length() > 0 {
        content.push(
          @components.region(aria_label="issue body", [
            @luna.raw_html(@markdown.md_to_html(detail.issue.body)),
          ]),
        )
      }
      if detail.comments.length() > 0 {
        content.push(
          @luna.h("h2", [], [
            @luna.text(
              "Comments (" + detail.comments.length().to_string() + ")",
            ),
          ]),
        )
        for comment in detail.comments {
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
      {
        status: 200,
        html: render_layout("#" + id + " " + detail.issue.title, content),
      }
    }
    None =>
      {
        status: 404,
        html: render_layout("Issue", [
          @luna.h("h1", [], [@luna.text("Issue #" + id)]),
          @luna.h("p", [], [@luna.text("issue not found")]),
        ]),
      }
  }
}
