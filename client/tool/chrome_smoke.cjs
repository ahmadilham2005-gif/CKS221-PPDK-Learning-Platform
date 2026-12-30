const { chromium } = require("playwright-core"),
  path = require("node:path");
(async () => {
  const b = await chromium.launch({ channel: "chrome" }),
    p = await b.newPage({ viewport: { width: 1280, height: 800 } });
  p.setDefaultTimeout(5500);
  try {
    await p.route("**/*", async (r) => {
      const url = new URL(r.request().url());
      if (url.href === "http://127.0.0.1:3000/api/login")
        return r.fulfill({
          json: { role: "child", userId: "1", token: "test" },
          headers: { "Access-Control-Allow-Origin": "*" },
        });
      if (url.origin !== "http://localhost:8123") return r.abort();
      return r
        .fulfill({
          path: path.join(
            process.cwd(),
            "client/build/web",
            url.pathname === "/" ? "index.html" : url.pathname,
          ),
        })
        .catch(() => r.abort());
    });
    const errors = [];
    p.on("pageerror", (e) => errors.push(e.message));
    await p.goto("http://localhost:8123/");
    await p.locator("flt-semantics-placeholder").evaluate((el) => el.click());
    const click = async (name) => {
      await p.getByRole("button", { name, exact: true }).click();
      console.log(name);
    };
    await click("Sun");
    await p.locator("input").last().fill("1234");
    await click("Sign in");
    await click("Count the stars");
    await click("1");
    await p.getByText("Try again", { exact: true }).first().waitFor();
    await click("2");
    await p.setViewportSize({ width: 800, height: 1280 });
    await click("3");
    await p.getByText("Session: 10 points", { exact: true }).waitFor();
    await click("Sign out");
    await p.getByRole("button", { name: "Sun" }).waitFor();
    if (errors.length) throw Error(errors.join(", "));
    console.log("PASS");
  } catch (e) {
    console.log(e.message.slice(0, 300));
    process.exitCode = 1;
  } finally {
    await b.close();
  }
})();
