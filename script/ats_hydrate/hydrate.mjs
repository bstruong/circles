#!/usr/bin/env node
// Draft-only SPA hydrate. No form fill / submit. Ashby: open Application tab for questions.
import { chromium } from "playwright"

const url = process.argv[2]
if (!url) { console.error("usage: hydrate.mjs <url>"); process.exit(2) }

const HOSTS = {
  "jobs.ashbyhq.com": "ashby", "jobs.gem.com": "gem",
  "boards.greenhouse.io": "greenhouse", "jobs.lever.co": "lever"
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

const browser = await chromium.launch({ headless: process.env.ATS_HYDRATE_HEADED !== "1" })
const page = await browser.newPage()
try {
  await page.goto(url, { waitUntil: "networkidle", timeout: 45000 })
  await sleep(500)

  const base = await page.evaluate((hosts) => {
    const provider = hosts[location.hostname.toLowerCase()]
    if (!provider) throw new Error(`unsupported host: ${location.hostname}`)
    const parts = location.pathname.split("/").filter(Boolean)
    const company = parts[0] || null
    const titleSel = {
      ashby: "h1.ashby-job-posting-heading, h1",
      gem: "h1, [class*='JobTitle'], [class*='job-title']",
      greenhouse: "h1",
      lever: "h2, .posting-headline h2, h1"
    }[provider]
    // Prefer description panes; broad [class*='ashby-job'] matches empty header first.
    const mainSel = {
      ashby: "#overview, .ashby-job-posting-description, .ashby-job-posting-right-pane, main",
      gem: "main, [class*='JobDescription'], article",
      greenhouse: "#content, main, .job__description, article",
      lever: ".content, .posting-page, main, article"
    }[provider]
    const title = document.querySelector(titleSel)?.innerText?.trim() ||
      document.title.replace(/\s*[|–-].*$/, "").trim()
    const main =
      [...document.querySelectorAll(mainSel)].find((el) => (el.innerText || "").trim().length > 80) ||
      document.body
    return {
      ats_provider: provider,
      canonical_url: location.href.split("#")[0].replace(/\/$/, "").replace(/\/application$/i, ""),
      company_name: company,
      role_title: title,
      jd_text: (main?.innerText || "").trim().slice(0, 20000)
    }
  }, HOSTS)

  // Ashby Application tab holds the form; Overview has no labels.
  if (base.ats_provider === "ashby") {
    const tab = page.getByRole("tab", { name: /^Application$/i })
    if (await tab.count()) {
      await tab.first().click()
      await page.waitForSelector("label.ashby-application-form-question-title", { timeout: 10000 }).catch(() => {})
      await sleep(400)
    }
  }

  const questions = await page.evaluate((provider) => {
    const nodes = provider === "ashby"
      ? [...document.querySelectorAll("label.ashby-application-form-question-title")]
      : [...document.querySelectorAll("label")]
    const list = (nodes.length ? nodes : [...document.querySelectorAll("label")])
    return list.map((l) => {
      const label = (l.innerText || "").trim()
      const forId = l.getAttribute("for")
      const input = forId ? document.getElementById(forId) : null
      const required = /(?:^|\s)_?required\b/i.test(l.className) ||
        !!(input && (input.required || input.getAttribute("aria-required") === "true"))
      const input_type = input
        ? (input.tagName === "TEXTAREA" ? "textarea" : (input.type || input.tagName.toLowerCase()))
        : null
      const q = { label }
      if (required) q.required = true
      if (forId) q.id = forId
      if (input_type) q.input_type = input_type
      return q
    }).filter((q) => q.label.length > 2 && q.label.length < 200).slice(0, 40)
  }, base.ats_provider)

  process.stdout.write(JSON.stringify({ ...base, questions }))
} catch (e) {
  console.error(e.message || e); process.exit(1)
} finally {
  await browser.close()
}
