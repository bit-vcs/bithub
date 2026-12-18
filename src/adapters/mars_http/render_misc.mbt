///|
fn render_tags_page(api : @core.ApiState) -> String {
  let tags = api.list_tags()
  let rows : Array[@luna.Node[Unit, String]] = []
  for tag in tags {
    let short_sha = if tag.sha.length() > 7 {
      String::unsafe_substring(tag.sha, start=0, end=7)
    } else {
      tag.sha
    }
    rows.push(
      @luna.h("tr", [], [
        @luna.h("td", [], [@luna.h("strong", [], [@luna.text(tag.name)])]),
        @luna.h("td", [], [
          @components.link("/commit/" + tag.sha, [@luna.text(short_sha)]),
        ]),
        @luna.h("td", [], [@luna.text(tag.message)]),
      ]),
    )
  }
  if rows.length() == 0 {
    rows.push(
      @luna.h("tr", [], [
        @luna.h("td", [("colspan", @luna.attr_static("3"))], [
          @luna.text("No tags"),
        ]),
      ]),
    )
  }
  let table = @luna.h("table", [("class", @luna.attr_static("wf-table"))], [
    @luna.h("thead", [], [
      @luna.h("tr", [], [
        @luna.h("th", [], [@luna.text("Tag")]),
        @luna.h("th", [], [@luna.text("SHA")]),
        @luna.h("th", [], [@luna.text("Message")]),
      ]),
    ]),
    @luna.h("tbody", [], rows),
  ])
  render_layout("Tags", [@luna.h("h1", [], [@luna.text("Tags")]), table])
}

///|
fn render_stats_page(api : @core.ApiState) -> String {
  let stats = api.repo_stats()
  let stat_items : Array[@luna.Node[Unit, String]] = [
    @luna.h("li", [], [@luna.text("Files: " + stats.file_count.to_string())]),
    @luna.h("li", [], [@luna.text("Commits: " + stats.commit_count.to_string())]),
    @luna.h("li", [], [
      @luna.text("Branches: " + stats.branch_count.to_string()),
    ]),
    @luna.h("li", [], [@luna.text("Issues: " + stats.issue_count.to_string())]),
    @luna.h("li", [], [
      @luna.text("Pull Requests: " + stats.pr_count.to_string()),
    ]),
  ]
  let content : Array[@luna.Node[Unit, String]] = [
    @luna.h("h1", [], [@luna.text("Repository Statistics")]),
    @luna.h("ul", [], stat_items),
  ]
  if stats.contributors.length() > 0 {
    content.push(@luna.h("h2", [], [@luna.text("Contributors")]))
    let contrib_rows : Array[@luna.Node[Unit, String]] = []
    for entry in stats.contributors {
      contrib_rows.push(
        @luna.h("tr", [], [
          @luna.h("td", [], [@luna.text(entry.0)]),
          @luna.h("td", [], [@luna.text(entry.1.to_string() + " commits")]),
        ]),
      )
    }
    content.push(
      @luna.h("table", [("class", @luna.attr_static("wf-table"))], [
        @luna.h("thead", [], [
          @luna.h("tr", [], [
            @luna.h("th", [], [@luna.text("Author")]),
            @luna.h("th", [], [@luna.text("Commits")]),
          ]),
        ]),
        @luna.h("tbody", [], contrib_rows),
      ]),
    )
  }
  render_layout("Stats", content)
}

///|
fn render_webhooks_page(api : @core.ApiState) -> String {
  let webhooks = api.list_webhooks()
  let rows : Array[@luna.Node[Unit, String]] = []
  for wh in webhooks {
    rows.push(
      @luna.h("tr", [], [
        @luna.h("td", [], [@luna.text(wh.id)]),
        @luna.h("td", [], [@luna.text(wh.event_type)]),
        @luna.h("td", [], [@luna.text(wh.source)]),
        @luna.h("td", [], [@luna.text(wh.triggered.to_string())]),
        @luna.h("td", [], [@luna.text(format_timestamp(wh.timestamp))]),
      ]),
    )
  }
  if rows.length() == 0 {
    rows.push(
      @luna.h("tr", [], [
        @luna.h("td", [("colspan", @luna.attr_static("5"))], [
          @luna.text("No webhooks received"),
        ]),
      ]),
    )
  }
  let table = @luna.h("table", [("class", @luna.attr_static("wf-table"))], [
    @luna.h("thead", [], [
      @luna.h("tr", [], [
        @luna.h("th", [], [@luna.text("Event ID")]),
        @luna.h("th", [], [@luna.text("Type")]),
        @luna.h("th", [], [@luna.text("Source")]),
        @luna.h("th", [], [@luna.text("Triggered")]),
        @luna.h("th", [], [@luna.text("Time")]),
      ]),
    ]),
    @luna.h("tbody", [], rows),
  ])
  render_layout("Webhooks", [
    @luna.h("h1", [], [@luna.text("Webhook Log")]),
    table,
  ])
}

///|
fn render_activity_page(api : @core.ApiState) -> String {
  let events = api.activity_feed()
  let items : Array[@luna.Node[Unit, String]] = []
  for event in events {
    let href = match event.kind {
      "commit" => "/commit/" + event.id
      "ci_run" => "/actions/runs/" + event.id
      "issue" => "/issues/" + event.id
      _ => "#"
    }
    items.push(
      @luna.h("tr", [], [
        @luna.h("td", [], [@luna.text(event.kind)]),
        @luna.h("td", [], [@components.link(href, [@luna.text(event.title)])]),
        @luna.h("td", [], [@luna.text(event.detail)]),
        @luna.h("td", [], [@luna.text(format_timestamp(event.timestamp))]),
      ]),
    )
  }
  if items.length() == 0 {
    items.push(
      @luna.h("tr", [], [
        @luna.h("td", [("colspan", @luna.attr_static("4"))], [
          @luna.text("No activity"),
        ]),
      ]),
    )
  }
  let table = @luna.h("table", [("class", @luna.attr_static("wf-table"))], [
    @luna.h("thead", [], [
      @luna.h("tr", [], [
        @luna.h("th", [], [@luna.text("Type")]),
        @luna.h("th", [], [@luna.text("Event")]),
        @luna.h("th", [], [@luna.text("Detail")]),
        @luna.h("th", [], [@luna.text("Time")]),
      ]),
    ]),
    @luna.h("tbody", [], items),
  ])
  render_layout("Activity", [@luna.h("h1", [], [@luna.text("Activity")]), table])
}
