// ZoD GamerZ live server status
// Setup:  npm i express cors gamedig   then   ALLOWED=217.156.22.182:27015 node status-server.mjs
// Paste  https://YOUR-HOST/status  into Admin > Site > "Live status API URL"
import express from "express";
import cors from "cors";
import { GameDig } from "gamedig";

const allowed = (process.env.ALLOWED || "").split(",").filter(Boolean); // ip:port list, keeps strangers from using your server as a scanner
const cache = {};
const app = express();
app.use(cors());

app.get("/status", async (req, res) => {
  const ip = String(req.query.ip || ""), port = Number(req.query.port || 27015), key = `${ip}:${port}`;
  if (allowed.length && !allowed.includes(key)) return res.status(403).json({ error: "not allowed" });
  if (cache[key] && Date.now() - cache[key].t < 15000) return res.json(cache[key].d);
  try {
    const s = await GameDig.query({ type: "cs16", host: ip, port });
    const d = { players: s.numplayers ?? s.players.length, max: s.maxplayers, map: s.map, name: s.name };
    cache[key] = { t: Date.now(), d };
    res.json(d);
  } catch (e) {
    res.status(504).json({ error: "offline" });
  }
});

app.listen(process.env.PORT || 3000, () => console.log("ZoD status service running"));
