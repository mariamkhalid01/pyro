// The newest release, with only what the page shows. Visitors talk to this site, never to GitHub's API.
export default async function handler(request, response) {
  const answer = await fetch("https://api.github.com/repos/mariamkhalid01/pyro/releases/latest", { headers: { "User-Agent": "pyro-site" } });
  if (!answer.ok && answer.status !== 404) return response.status(502).json({ error: "unavailable" });
  const release = answer.ok ? await answer.json() : null;
  const dmg = release?.assets.find(a => a.name.endsWith(".dmg"));
  response.setHeader("Cache-Control", "public, s-maxage=300, stale-while-revalidate=3600");
  response.status(200).json(dmg ? { version: release.tag_name.replace(/^v/, ""), size: dmg.size, date: release.published_at } : { version: null });
}
