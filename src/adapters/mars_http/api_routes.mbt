///|
/// Register all JSON API routes (POST /api/*).
/// These are pure data endpoints — no HTML rendering, no UI dependencies.
/// Any UI implementation can reuse these routes unchanged.
fn register_api_routes(app : @mars.Server, api : @core.ApiState) -> Unit {
  app.post(
    "/api/webhook/relay",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(_) else { return }
      let json_opt = ctx.body_json()
      match json_opt {
        Some(json) => {
          let runs = api.process_relay_webhook(json)
          // Auto-spawn CI containers if orchestrator is configured
          let spawn_config = get_spawn_config(ctx)
          match spawn_config {
            Some(config) =>
              for run in runs {
                let requests = api.build_spawn_requests(run.id)
                for req in requests {
                  @core.fire_spawn_request(config, req) |> ignore
                }
              }
            None => ()
          }
          // Log webhook
          let event_id = extract_json_string(json, "event_id")
          let event_type = extract_json_string(json, "event_type")
          let source = extract_json_string(json, "source")
          api.log_webhook(
            event_id,
            event_type,
            source,
            now_epoch_string(),
            runs.length(),
          )
          let resp : Map[String, Json] = Map([])
          resp.set("triggered", Json(runs.length()))
          ctx.json(Json(resp))
        }
        None => {
          let err : Map[String, Json] = Map([])
          err.set("error", Json("invalid json"))
          ctx.json(Json(err), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/actions/runs/status",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(_) else { return }
      let json_opt = ctx.body_json()
      match json_opt {
        Some(json) => {
          guard json is Object(obj) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("invalid payload"))
            return ctx.json(Json(e), status=400)
          }
          let run_id = match obj.get("run_id") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing run_id"))
              return ctx.json(Json(e), status=400)
            }
          }
          let job_id = match obj.get("job_id") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing job_id"))
              return ctx.json(Json(e), status=400)
            }
          }
          let step_index = match obj.get("step_index") {
            Some(Number(n, ..)) => n.to_int()
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing step_index"))
              return ctx.json(Json(e), status=400)
            }
          }
          let status = match obj.get("status") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing status"))
              return ctx.json(Json(e), status=400)
            }
          }
          let timestamp = timestamp_or_now(
            match obj.get("timestamp") {
              Some(String(s)) => s
              _ => ""
            },
          )
          let ok = api.update_step_status(
            run_id, job_id, step_index, status, timestamp,
          )
          let resp : Map[String, Json] = Map([])
          resp.set("ok", Json(ok))
          ctx.json(Json(resp))
        }
        None => {
          let e : Map[String, Json] = Map([])
          e.set("error", Json("invalid json"))
          ctx.json(Json(e), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/issues",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(token_info) else { return }
      match ctx.body_json() {
        Some(json) => {
          guard json is Object(obj) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("invalid payload"))
            return ctx.json(Json(e), status=400)
          }
          let title = match obj.get("title") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing title"))
              return ctx.json(Json(e), status=400)
            }
          }
          let body = match obj.get("body") {
            Some(String(s)) => s
            _ => ""
          }
          let author = match obj.get("author") {
            Some(String(s)) => s
            _ => token_info.identity
          }
          let timestamp = timestamp_or_now(
            match obj.get("timestamp") {
              Some(String(s)) => s
              _ => ""
            },
          )
          let id = api.create_issue(title, body, author, timestamp)
          let resp : Map[String, Json] = Map([])
          resp.set("id", Json(id))
          ctx.json(Json(resp))
        }
        None => {
          let e : Map[String, Json] = Map([])
          e.set("error", Json("invalid json"))
          ctx.json(Json(e), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/issues/:id/comments",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(token_info) else { return }
      let issue_id = ctx.param("id").unwrap_or("")
      if issue_id.length() == 0 {
        let e : Map[String, Json] = Map([])
        e.set("error", Json("missing issue id"))
        return ctx.json(Json(e), status=400)
      }
      match ctx.body_json() {
        Some(json) => {
          guard json is Object(obj) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("invalid payload"))
            return ctx.json(Json(e), status=400)
          }
          let body = match obj.get("body") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing body"))
              return ctx.json(Json(e), status=400)
            }
          }
          let author = match obj.get("author") {
            Some(String(s)) => s
            _ => token_info.identity
          }
          let timestamp = timestamp_or_now(
            match obj.get("timestamp") {
              Some(String(s)) => s
              _ => ""
            },
          )
          let ok = api.add_comment(issue_id, author, body, timestamp)
          let resp : Map[String, Json] = Map([])
          resp.set("ok", Json(ok))
          if !ok {
            resp.set("error", Json("issue not found"))
          }
          ctx.json(Json(resp))
        }
        None => {
          let e : Map[String, Json] = Map([])
          e.set("error", Json("invalid json"))
          ctx.json(Json(e), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/files",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(token_info) else { return }
      match ctx.body_json() {
        Some(json) => {
          guard json is Object(obj) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("invalid payload"))
            return ctx.json(Json(e), status=400)
          }
          let path = match obj.get("path") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing path"))
              return ctx.json(Json(e), status=400)
            }
          }
          let content = match obj.get("content") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing content"))
              return ctx.json(Json(e), status=400)
            }
          }
          let message = match obj.get("message") {
            Some(String(s)) => s
            _ => "Edit " + path
          }
          let author = match obj.get("author") {
            Some(String(s)) => s
            _ => token_info.identity
          }
          let timestamp = timestamp_or_now(
            match obj.get("timestamp") {
              Some(String(s)) => s
              _ => ""
            },
          )
          let result = api.edit_file(path, content, message, author, timestamp)
          let resp : Map[String, Json] = Map([])
          resp.set("ok", Json(result.ok))
          if result.ok {
            resp.set("commit_sha", Json(result.commit_sha))
          } else {
            resp.set("error", Json(result.error))
          }
          ctx.json(Json(resp))
        }
        None => {
          let e : Map[String, Json] = Map([])
          e.set("error", Json("invalid json"))
          ctx.json(Json(e), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/files/sync",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(_) else { return }
      match ctx.body_json() {
        Some(json) => {
          guard json is Object(obj) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("invalid payload"))
            return ctx.json(Json(e), status=400)
          }
          guard obj.get("files") is Some(Array(files_arr)) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("missing files array"))
            return ctx.json(Json(e), status=400)
          }
          let mut synced = 0
          for item in files_arr {
            guard item is Object(file_obj) else { continue }
            let path = match file_obj.get("path") {
              Some(String(s)) => s
              _ => continue
            }
            let content = match file_obj.get("content") {
              Some(String(s)) => s
              _ => continue
            }
            api.store.set_string(path, content)
            synced += 1
          }
          let resp : Map[String, Json] = Map([])
          resp.set("synced", Json(synced))
          ctx.json(Json(resp))
        }
        None => {
          let e : Map[String, Json] = Map([])
          e.set("error", Json("invalid json"))
          ctx.json(Json(e), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/pulls/:id/comments",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(token_info) else { return }
      let pr_id = ctx.param("id").unwrap_or("")
      match ctx.body_json() {
        Some(json) => {
          guard json is Object(obj) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("invalid payload"))
            return ctx.json(Json(e), status=400)
          }
          let body = match obj.get("body") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing body"))
              return ctx.json(Json(e), status=400)
            }
          }
          let author = match obj.get("author") {
            Some(String(s)) => s
            _ => token_info.identity
          }
          let timestamp = timestamp_or_now(
            match obj.get("timestamp") {
              Some(String(s)) => s
              _ => ""
            },
          )
          let ok = api.add_pr_comment(pr_id, author, body, timestamp)
          let resp : Map[String, Json] = Map([])
          resp.set("ok", Json(ok))
          ctx.json(Json(resp))
        }
        None => {
          let e : Map[String, Json] = Map([])
          e.set("error", Json("invalid json"))
          ctx.json(Json(e), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/issues/:id/state",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(_) else { return }
      let issue_id = ctx.param("id").unwrap_or("")
      match ctx.body_json() {
        Some(json) => {
          guard json is Object(obj) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("invalid payload"))
            return ctx.json(Json(e), status=400)
          }
          let state = match obj.get("state") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing state (open/closed)"))
              return ctx.json(Json(e), status=400)
            }
          }
          let ok = api.update_issue_state(issue_id, state)
          let resp : Map[String, Json] = Map([])
          resp.set("ok", Json(ok))
          ctx.json(Json(resp))
        }
        None => {
          let e : Map[String, Json] = Map([])
          e.set("error", Json("invalid json"))
          ctx.json(Json(e), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/pulls",
    @mars.handler(async fn(ctx) {
      guard require_write(api, ctx) is Some(token_info) else { return }
      match ctx.body_json() {
        Some(json) => {
          guard json is Object(obj) else {
            let e : Map[String, Json] = Map([])
            e.set("error", Json("invalid payload"))
            return ctx.json(Json(e), status=400)
          }
          let title = match obj.get("title") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing title"))
              return ctx.json(Json(e), status=400)
            }
          }
          let body = match obj.get("body") {
            Some(String(s)) => s
            _ => ""
          }
          let base_ref = match obj.get("base") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing base"))
              return ctx.json(Json(e), status=400)
            }
          }
          let head_ref = match obj.get("head") {
            Some(String(s)) => s
            _ => {
              let e : Map[String, Json] = Map([])
              e.set("error", Json("missing head"))
              return ctx.json(Json(e), status=400)
            }
          }
          let author = match obj.get("author") {
            Some(String(s)) => s
            _ => token_info.identity
          }
          let timestamp = timestamp_or_now(
            match obj.get("timestamp") {
              Some(String(s)) => s
              _ => ""
            },
          )
          let id = api.create_pull_request(
            title, body, author, base_ref, head_ref, timestamp,
          )
          let resp : Map[String, Json] = Map([])
          resp.set("id", Json(id))
          ctx.json(Json(resp))
        }
        None => {
          let e : Map[String, Json] = Map([])
          e.set("error", Json("invalid json"))
          ctx.json(Json(e), status=400)
        }
      }
    }),
  )
  app.post(
    "/api/pulls/:id/merge",
    @mars.handler(fn(ctx) {
      guard require_write(api, ctx) is Some(_) else { return }
      let pr_id = ctx.param("id").unwrap_or("")
      let ok = api.merge_pull_request(pr_id)
      let resp : Map[String, Json] = Map([])
      resp.set("ok", Json(ok))
      ctx.json(Json(resp))
    }),
  )
  app.post(
    "/api/pulls/:id/close",
    @mars.handler(fn(ctx) {
      guard require_write(api, ctx) is Some(_) else { return }
      let pr_id = ctx.param("id").unwrap_or("")
      let ok = api.close_pull_request(pr_id)
      let resp : Map[String, Json] = Map([])
      resp.set("ok", Json(ok))
      ctx.json(Json(resp))
    }),
  )
  app.post(
    "/api/trigger",
    @mars.handler(fn(ctx) {
      guard require_write(api, ctx) is Some(_) else { return }
      let runs = api.process_relay_webhook({
        "event_type": "relay.incoming_ref",
        "event_id": "local-" + @core.simple_hash(now_epoch_string()),
        "ref": "refs/relay/incoming/main",
        "source": "local-trigger",
        "occurred_at": 0,
        "room": "main",
        "target": "session:local",
      })
      let resp : Map[String, Json] = Map([])
      resp.set("triggered", Json(runs.length()))
      ctx.json(Json(resp))
    }),
  )
}
