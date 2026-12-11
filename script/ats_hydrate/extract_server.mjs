#!/usr/bin/env node
// Compose-side Playwright extract HTTP. Draft-only — no form fill / submit.
import http from "node:http"
import { spawn } from "node:child_process"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const root = dirname(fileURLToPath(import.meta.url))
const port = Number(process.env.PORT || 8787)

function runHydrate(url) {
  return new Promise((resolve, reject) => {
    const child = spawn(process.execPath, [join(root, "hydrate.mjs"), url], {
      cwd: root,
      env: process.env
    })
    let out = "", err = ""
    child.stdout.on("data", (d) => { out += d })
    child.stderr.on("data", (d) => { err += d })
    child.on("error", reject)
    child.on("close", (code) => {
      if (code === 0) resolve(out)
      else reject(new Error((err || out || `hydrate exit ${code}`).trim().slice(0, 500)))
    })
  })
}

const server = http.createServer(async (req, res) => {
  if (req.method === "GET" && req.url === "/up") {
    res.writeHead(200, { "content-type": "text/plain" })
    res.end("ok")
    return
  }
  if (req.method === "POST" && req.url === "/extract") {
    let raw = ""
    for await (const chunk of req) raw += chunk
    let url
    try { url = JSON.parse(raw).url } catch { res.writeHead(400); res.end("bad json"); return }
    if (!url) { res.writeHead(400); res.end("url required"); return }
    try {
      const json = await runHydrate(url)
      res.writeHead(200, { "content-type": "application/json" })
      res.end(json)
    } catch (e) {
      res.writeHead(502, { "content-type": "text/plain" })
      res.end(String(e.message || e).slice(0, 500))
    }
    return
  }
  res.writeHead(404)
  res.end("not found")
})

server.listen(port, "0.0.0.0", () => {
  console.log(`ats extract listening on ${port}`)
})
