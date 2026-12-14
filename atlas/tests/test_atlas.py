#!/usr/bin/env python3
"""Tests de Atlas (stdlib). Correr: python3 atlas/tests/test_atlas.py"""
import importlib.machinery, importlib.util, json, os, shutil, subprocess, tempfile, unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
FIX = Path(__file__).resolve().parent / "fixture_rutinas.txt"


def load_prep():
    loader = importlib.machinery.SourceFileLoader("preparar_mod", str(HERE / "preparar"))
    spec = importlib.util.spec_from_loader("preparar_mod", loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


P = load_prep()


class Env:
    def __init__(self, bots, cfg, deleted=()):
        self.tmp = tempfile.TemporaryDirectory()
        t = Path(self.tmp.name)
        self.data, self.atlas = t / "data", t / "atlas"
        self.atlas.mkdir()
        (self.data / "agents").mkdir(parents=True)
        (self.data / "deleted-agents.json").write_text(json.dumps({"version": 1, "agents": {d: {} for d in deleted}}))
        for aid, prof in bots.items():
            d = self.data / "agents" / aid
            d.mkdir()
            (d / "profile.json").write_text(json.dumps(prof))
        (self.atlas / "bots-olympus.json").write_text(json.dumps(cfg))
        self.env = dict(os.environ, ATLAS_DIR=str(self.atlas), ATLAS_DATA=str(self.data), ATLAS_TODAY="2026-12-13")

    def run(self, script, stdin="", args=()):
        return subprocess.run([str(HERE / script), *args], input=stdin, capture_output=True, text=True, env=self.env)

    def state(self):
        return json.loads((self.atlas / "estado.json").read_text())

    def set_cfg(self, cfg):
        (self.atlas / "bots-olympus.json").write_text(json.dumps(cfg))


COOPER_ID = "11111111-1111-4111-8111-111111111111"
BOTS = {
    COOPER_ID: {"name": "Cooper", "description": "News agent for AI, tech, venture capital, and business. Delivers a briefing.\n\nInstrucciones secretas."},
    "22222222-2222-4222-8222-222222222222": {"name": "Alfred", "description": "Designs bots."},
    "33333333-3333-4333-8333-333333333333": {"name": "Concierge", "description": "Concierge general."},
    "44444444-4444-4444-8444-444444444444": {"name": "Tempo", "description": "Soy Tempo, coach de ritmo. Mail x@y.z"},
}
R = ("--rutinas", str(FIX))


class T(unittest.TestCase):
    def test_slug_and_names(self):
        self.assertEqual(P.slugify("Ventas Ñandú  v2!"), "ventas-nandu-v2")
        self.assertEqual(P.fix_name("a/b:c  d" + "x" * 80), ("a b c d" + "x" * 80)[:64])
        self.assertEqual(P.fix_names(["b", "a", "a", "!!"]), ["a", "b"])
        self.assertEqual(len(P.fix_names([str(i) for i in range(80)])), 50)
        self.assertEqual(P.fix_name("Weekly Company & Grok Bot Improvement Review"), "Weekly Company Grok Bot Improvement Review")
        self.assertEqual(P.fix_name("¿Hay partido? Local vs Visita 1/12"), "Hay partido Local vs Visita 1 12")

    def test_sanitize(self):
        for bad in ["a@b.com", "https://x.io/a?token=abc", "sk-live-abcdefghijkl", "password: hunter2", "+54 9 11 5555-1234",
                    "ghp_" + "a" * 30, "Bearer abc.def", "A1b2C3d4E5f6G7h8I9j0K1l2"]:
            self.assertIn(P.REDACT, P.sanitize("x " + bad + " y"), bad)
        self.assertEqual(P.sanitize("Del 2026-11-30 al 2026-12-02 en https://example.com/llms-full.txt"),
                         "Del 2026-11-30 al 2026-12-02 en https://example.com/llms-full.txt")

    def test_cron(self):
        h = P.humanize_cron
        self.assertEqual(h("0 8 * * *", "UTC"), "todos los días 8:00 UTC")
        self.assertEqual(h("CRON_TZ=America/Los_Angeles 0 8 * * *", ""), "todos los días 8:00 America/Los_Angeles")
        self.assertEqual(h("CRON_TZ=America/Los_Angeles 0 13 * * 1-5", ""), "lunes a viernes 13:00 America/Los_Angeles")
        self.assertEqual(h("0 9 * * 1", ""), "lunes 9:00")
        self.assertEqual(h("44 8 * * 1-5", "America/Buenos_Aires"), "lunes a viernes 8:44 America/Buenos_Aires")
        self.assertEqual(h("0 9 * * 1,3", ""), "lunes, miércoles 9:00")
        self.assertEqual(h("0 * * * *", ""), "cada hora")
        self.assertEqual(h("CRON_TZ=America/New_York 30 13 1 12 *", ""), "una vez 1/12 13:30 America/New_York")
        self.assertEqual(h("*/5 * * * *", ""), "cron */5 * * * *")

    def test_extract_and_incomplete(self):
        o = P.extract_json_object(FIX.read_text())
        self.assertEqual(len(o["results"]), 4)
        e = Env(BOTS, {"Cooper": {"area": "test", "owner": "X"}})
        for bad in ['{"total":9,"results":[]}', '{"total":0,"results":[],"nextCursor":"abc"}', "sin json"]:
            f = e.atlas / "bad.txt"
            f.write_text(bad)
            r = e.run("preparar", args=("--rutinas", str(f)))
            self.assertNotEqual(r.returncode, 0, bad)
            self.assertIn("preparar:", r.stderr)
        r = e.run("preparar", args=("--rutinas", str(e.atlas / "nope.txt")))
        self.assertNotEqual(r.returncode, 0)

    def test_server_routines_cooper(self):
        e = Env(BOTS, {"Cooper": {"area": "test", "owner": "X", "conectores": ["Slack"]}})
        pages = json.loads(e.run("preparar", args=R).stdout)
        c = pages[0]["content"]
        self.assertEqual(pages[0]["path"], "bots/test/cooper.md")
        self.assertIn("schedule: todos los días 8:00 America/Los_Angeles\n", c)  # la pausada no cuenta
        self.assertIn("routines: [Daily AI tech VC briefing, Midday competitor alert]\n", c)
        self.assertIn("skills: []\n", c)
        self.assertTrue(c.endswith("\n\nConectores: Slack.\n"))
        self.assertNotIn("Instrucciones secretas", c)
        self.assertEqual(P.validate(c, pages[0]["path"]), [])

    def test_paused_all_and_no_connectors_line(self):
        e = Env(BOTS, {"Alfred": {"area": "t", "owner": "X"}, "Concierge": {"area": "t", "owner": "X", "conectores": []},
                       "Tempo": {"area": "t", "owner": "X", "skills": ["a/b"]}})
        pages = {p["path"]: p["content"] for p in json.loads(e.run("preparar", args=R).stdout)}
        a = pages["bots/t/alfred.md"]
        self.assertIn("schedule: a pedido (rutinas pausadas)\n", a)
        self.assertIn("routines: [Weekly Company Grok Bot Improvement Review]\n", a)
        self.assertNotIn("Conectores", a)
        self.assertIn("Conectores: ninguno.", pages["bots/t/concierge.md"])
        self.assertIn("routines: [Hay partido Local vs Visita 1 12]\n", pages["bots/t/concierge.md"])
        t = pages["bots/t/tempo.md"]
        self.assertIn("schedule: a pedido\n", t); self.assertIn("routines: []\nskills: [a b]\n", t)
        self.assertNotIn("x@y.z", t)

    def test_fallback_manual_and_missing(self):
        e = Env(BOTS, {"Cooper": {"area": "t", "owner": "X", "rutinas": [{"nombre": "Briefing", "horario": "diario 8am"}]},
                       "Alfred": {"area": "t", "owner": "X", "rutinas": []},
                       "Tempo": {"area": "t", "owner": "X"}})
        pages = {p["path"]: p["content"] for p in json.loads(e.run("preparar").stdout)}
        self.assertIn("schedule: diario 8am\n", pages["bots/t/cooper.md"]); self.assertIn("routines: [Briefing]\n", pages["bots/t/cooper.md"])
        self.assertIn("schedule: a pedido\n", pages["bots/t/alfred.md"]); self.assertIn("routines: []\n", pages["bots/t/alfred.md"])
        self.assertNotIn("bots/t/tempo.md", pages)
        run = e.state()["run"]
        self.assertEqual(run["sin_datos_rutinas"], ["Tempo"])
        self.assertEqual(run["faltan_datos"]["Tempo"], ["skills", "conectores", "rutinas"])

    def test_summary_faltan(self):
        e = Env(BOTS, {"Tempo": {"area": "t", "owner": "X"}, "Cooper": {"area": "t", "owner": "X", "skills": []}})
        # sin publicar nada? hay cambios -> JSON; el resumen sale por registrar
        out = e.run("preparar", args=R).stdout
        pages = json.loads(out)
        r = e.run("registrar", json.dumps([{"path": p["path"], "respuesta": "Published ok"} for p in pages]))
        self.assertIn("Publicados (2)", r.stdout)
        self.assertIn("Faltan datos: Cooper (conectores), Tempo (skills, conectores)", r.stdout)
        self.assertIn("Sin área (2): Alfred, Concierge", r.stdout)
        lines = e.run("preparar", args=R).stdout.split("\n")
        self.assertEqual(lines[0], "NADA")
        self.assertIn("2 sin cambios", lines[1])
        self.assertIn("Sin datos de rutinas (0)", lines[1])
        self.assertIn("Faltan datos: Cooper (conectores), Tempo (skills, conectores)", lines[1])

    def test_determinism(self):
        e = Env(BOTS, {"Cooper": {"area": "test", "owner": "X", "conectores": ["Slack"]}})
        o1 = e.run("preparar", args=R).stdout
        os.remove(e.atlas / "estado.json")
        self.assertEqual(e.run("preparar", args=R).stdout, o1)

    def test_registrar_refusal_and_change(self):
        e = Env(BOTS, {"Cooper": {"area": "test", "owner": "X"}})
        p = json.loads(e.run("preparar", args=R).stdout)[0]["path"]
        r = e.run("registrar", json.dumps([{"path": p, "respuesta": "Olympus refused: only someone with a role in test writes its bots"}]))
        self.assertIn("Rechazados (1): Cooper (only someone with a role in test writes its bots)", r.stdout)
        self.assertEqual(json.loads(e.run("preparar", args=R).stdout)[0]["note"], "Alta del bot")
        r = e.run("registrar", json.dumps([{"path": p, "respuesta": "Olympus failed: internal error"}]))
        self.assertIn("falla: internal error", r.stdout)
        e.run("registrar", json.dumps([{"path": p, "respuesta": "Published %s as version 1." % p}]))
        e.set_cfg({"Cooper": {"area": "test", "owner": "Ana", "conectores": ["Slack"]}})
        self.assertEqual(json.loads(e.run("preparar", args=R).stdout)[0]["note"], "Cambió: owner, texto")

    def test_truncation_and_validation(self):
        long = " ".join("Oración número %d con relleno suficiente para ocupar bastante lugar en la página." % i for i in range(60))
        does, _ = P.describe(long)
        self.assertLessEqual(len(does), 200)
        body = P.build_body(None, ["é" * 280] * 20, ["a"])
        self.assertLessEqual(P.utf8_len(body), 2048)
        self.assertTrue(body.endswith("Conectores: a.\n"))
        self.assertLessEqual(P.utf8_len(P.build_body(None, ["é" * 280] * 20, None)), 2048)
        s = P.join_schedule(["todos los días 8:00 America/Los_Angeles"] * 12)
        self.assertLessEqual(len(s), 200)
        self.assertTrue(s.endswith("; …"))
        base = dict(area="x", owner="o", schedule="a pedido", does="d", routines=[], skills=[], texto="Conectores: ninguno.\n")
        path = "bots/x/y.md"
        self.assertEqual(P.validate(P.render(base), path), [])
        for k, v in [("owner", ""), ("does", "x" * 201), ("area", "z"), ("routines", ["a" * 65]), ("routines", ["ñ"]),
                     ("skills", [str(i) for i in range(51)]), ("texto", "x" * 2049 + "\n")]:
            f = dict(base); f[k] = v
            self.assertTrue(P.validate(P.render(f), path), (k, v))
        f = dict(base); f["does"] = "a\nkind: bot"
        self.assertTrue(P.validate(P.render(f), path))

    def test_gone_bot(self):
        e = Env(BOTS, {"Cooper": {"area": "test", "owner": "X"}})
        p = json.loads(e.run("preparar", args=R).stdout)[0]["path"]
        e.run("registrar", json.dumps([{"path": p, "respuesta": "Published x"}]))
        shutil.rmtree(e.data / "agents" / COOPER_ID)
        e.env["ATLAS_TODAY"] = "2026-12-20"
        g = json.loads(e.run("preparar", args=R).stdout)[0]
        self.assertEqual(g["note"], "El bot ya no existe")
        self.assertIn("---\nEste bot ya no existe desde 2026-12-20.\n", g["content"])
        self.assertIn("schedule: todos los días 8:00 America/Los_Angeles", g["content"])
        e.env["ATLAS_TODAY"] = "2027-01-05"
        self.assertEqual(json.loads(e.run("preparar", args=R).stdout)[0]["content"], g["content"])

    def test_deleted_skipped_and_empty_json(self):
        bots = dict(BOTS); bots["dead"] = {"name": "Borrado", "description": "x."}
        e = Env(bots, {}, deleted=["dead"])
        out = e.run("preparar").stdout.split("\n")
        self.assertEqual(out[0], "NADA")
        self.assertIn("Sin área (4)", out[1])
        self.assertNotIn("Borrado", out[1])

    def test_bot_nuevo_once(self):
        # NADA path: se anuncia una vez y queda listado como sin area
        e = Env(BOTS, {})
        l1 = e.run("preparar").stdout.split("\n")[1]
        self.assertTrue(l1.startswith("Bot nuevo: Alfred, Concierge, Cooper, Tempo. Decime área y owner. "), l1)
        l2 = e.run("preparar").stdout.split("\n")[1]
        self.assertFalse(l2.startswith("Bot nuevo"), l2)
        self.assertIn("Sin área (4)", l2)
        # publish path: se anuncia en registrar
        bots = dict(BOTS); bots["nuevo-id"] = {"name": "Zeta", "description": "Bot nuevo."}
        for aid, prof in bots.items():
            d = e.data / "agents" / aid; d.mkdir(exist_ok=True); (d / "profile.json").write_text(json.dumps(prof))
        e.set_cfg({"Cooper": {"area": "test", "owner": "X"}})
        pages = json.loads(e.run("preparar", args=R).stdout)
        r = e.run("registrar", json.dumps([{"path": p["path"], "respuesta": "Published ok"} for p in pages])).stdout
        self.assertTrue(r.startswith("Bot nuevo: Zeta. Decime área y owner. Revisé"), r)
        # bot que solo aparece en la lista del servidor
        f = e.atlas / "srv.txt"
        f.write_text('{"total":1,"results":[{"name":"r","bot":{"id":"zzz","name":"Solo Servidor"},"state":"enabled","cron":"0 8 * * *"}]}')
        e.set_cfg({})
        l3 = e.run("preparar", args=("--rutinas", str(f))).stdout.split("\n")[1]
        self.assertTrue(l3.startswith("Bot nuevo: Solo Servidor. Decime área y owner. "), l3)
        l4 = e.run("preparar", args=("--rutinas", str(f))).stdout.split("\n")[1]
        self.assertNotIn("Bot nuevo", l4)
        self.assertIn("Solo Servidor", l4)

    def test_invalid_page_not_output(self):
        e = Env(BOTS, {"Cooper": {"area": "ve ntas", "owner": "J"}})
        out = e.run("preparar", args=R).stdout
        self.assertTrue(out.startswith("NADA"))
        self.assertIn("Inválidas", out)


if __name__ == "__main__":
    unittest.main()
